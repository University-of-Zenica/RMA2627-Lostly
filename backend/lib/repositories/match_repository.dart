import 'package:postgres/postgres.dart';

class MatchRepository {
  MatchRepository(this._database);

  final Connection _database;

  static const _personalPendingMatches = '''
    FROM matches m
    JOIN item_reports owned
      ON owned.report_id IN (m.lost_report_id, m.found_report_id)
    JOIN item_reports candidate ON candidate.report_id = CASE
      WHEN owned.report_id = m.lost_report_id THEN m.found_report_id
      ELSE m.lost_report_id
    END
    LEFT JOIN groups owned_group ON owned_group.group_id = owned.group_id
    LEFT JOIN groups candidate_group ON candidate_group.group_id = candidate.group_id
    LEFT JOIN communities owned_community ON owned_community.id = owned.community_id
    LEFT JOIN communities candidate_community ON candidate_community.id = candidate.community_id
    JOIN users reporter ON reporter.user_id = candidate.user_id
    WHERE owned.user_id = \$1 AND candidate.user_id <> owned.user_id
      AND m.status = 'PENDING'
      AND owned.status = 'OPEN' AND candidate.status = 'OPEN'
      AND NOT COALESCE(owned_group.is_private, FALSE)
      AND NOT COALESCE(candidate_group.is_private, FALSE)
      AND (owned_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
        SELECT 1 FROM community_members cm
        WHERE cm.community_id = owned.community_id AND cm.user_id = \$1
      ))
      AND (candidate_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
        SELECT 1 FROM community_members cm
        WHERE cm.community_id = candidate.community_id AND cm.user_id = \$1
      ))
    ''';

  Future<Map<String, Object?>> getPendingSummary(String userId) async {
    final result = await _database.execute(
      'SELECT COUNT(*)::int $_personalPendingMatches',
      parameters: [userId],
    );
    return {'count': result.first[0], 'group': ''};
  }

  Future<List<Map<String, Object?>>> listPending(String userId) async {
    final result = await _database.execute(
      '''SELECT m.match_id, m.similarity_score::double precision, candidate.title,
        candidate.location_name, reporter.name, m.status,
        owned.report_id, owned.title, candidate.report_id, candidate.type
      $_personalPendingMatches
      ORDER BY (owned.community_event_id IS NOT NULL
          AND candidate.community_event_id = owned.community_event_id) DESC,
        (owned.community_id IS NOT NULL
          AND candidate.community_id = owned.community_id) DESC,
        m.similarity_score DESC NULLS LAST, m.created_at DESC, m.match_id''',
      parameters: [userId],
    );
    return [
      for (final row in result)
        {
          'id': row[0].toString(),
          'score': row[1],
          'title': row[2],
          'location': row[3],
          'reporter': row[4],
          'status': row[5],
          'ownedReportId': row[6].toString(),
          'ownedReportTitle': row[7],
          'candidateReportId': row[8].toString(),
          'candidateReportType': row[9],
        },
    ];
  }
}

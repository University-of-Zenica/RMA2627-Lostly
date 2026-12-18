import 'dart:convert';

import 'package:postgres/postgres.dart';

import '../services/media_storage.dart';

class MatchRepository {
  MatchRepository(this._database, [MediaStorage? storage])
    : _storage = storage ?? MediaStorage.fromEnvironment();

  final Connection _database;
  final MediaStorage _storage;

  static const visibilityFilter = '''
    AND NOT EXISTS (SELECT 1 FROM users owner WHERE owner.user_id IN (lost.user_id, found.user_id) AND owner.suspended)
    AND COALESCE(lost.closed_reason, '') NOT IN ('MODERATION_REMOVED', 'STOLEN')
    AND COALESCE(found.closed_reason, '') NOT IN ('MODERATION_REMOVED', 'STOLEN')
    AND (NOT COALESCE(lost_group.is_private, FALSE) OR EXISTS (
      SELECT 1 FROM group_members gm
      WHERE gm.group_id = lost.group_id AND gm.user_id = \$1
    ))
    AND (NOT COALESCE(found_group.is_private, FALSE) OR EXISTS (
      SELECT 1 FROM group_members gm
      WHERE gm.group_id = found.group_id AND gm.user_id = \$1
    ))
    AND (lost_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
      SELECT 1 FROM community_members cm
      WHERE cm.community_id = lost.community_id AND cm.user_id = \$1
    ))
    AND (found_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
      SELECT 1 FROM community_members cm
      WHERE cm.community_id = found.community_id AND cm.user_id = \$1
    ))
  ''';

  static const _matchSelect = '''
    SELECT m.match_id::text, m.similarity_score::float8, m.status,
      m.match_reasons,
      (SELECT c.conversation_id::text FROM conversations c
        WHERE c.related_match_id = m.match_id LIMIT 1),
      lost.report_id::text, lost.title, lost.created_at,
      lost.location_name, lost_category.name, lost.description, lost.colors,
      lost.occurred_on::text, lost.occurred_time,
      lost.location_lat::float8, lost.location_lng::float8,
      lost.community_id::text, lost_community.name,
      lost.community_event_id::text, lost_event.title, lost_user.name,
      found.report_id::text, found.title, found.created_at,
      found.location_name, found_category.name, found.description, found.colors,
      found.occurred_on::text, found.occurred_time,
      found.location_lat::float8, found.location_lng::float8,
      found.community_id::text, found_community.name,
      found.community_event_id::text, found_event.title, found_user.name,
      (SELECT p.photo_url FROM item_photos p WHERE p.report_id = lost.report_id
       ORDER BY p.position, p.created_at, p.photo_id LIMIT 1),
      (SELECT p.photo_url FROM item_photos p WHERE p.report_id = found.report_id
       ORDER BY p.position, p.created_at, p.photo_id LIMIT 1)
    FROM matches m
    JOIN item_reports lost ON lost.report_id = m.lost_report_id
    JOIN item_reports found ON found.report_id = m.found_report_id
    JOIN users lost_user ON lost_user.user_id = lost.user_id
    JOIN users found_user ON found_user.user_id = found.user_id
    JOIN categories lost_category ON lost_category.category_id = lost.category_id
    JOIN categories found_category ON found_category.category_id = found.category_id
    LEFT JOIN communities lost_community ON lost_community.id = lost.community_id
    LEFT JOIN communities found_community ON found_community.id = found.community_id
    LEFT JOIN community_events lost_event
      ON lost_event.id = lost.community_event_id
    LEFT JOIN community_events found_event
      ON found_event.id = found.community_event_id
    LEFT JOIN groups lost_group ON lost_group.group_id = lost.group_id
    LEFT JOIN groups found_group ON found_group.group_id = found.group_id
  ''';

  static const _personalPendingMatches = '''
    SELECT m.match_id, m.similarity_score,
      CASE WHEN lost.user_id = \$1 THEN lost.report_id ELSE found.report_id END,
      CASE WHEN lost.user_id = \$1 THEN lost.title ELSE found.title END,
      CASE WHEN lost.user_id = \$1 THEN found.report_id ELSE lost.report_id END,
      CASE WHEN lost.user_id = \$1 THEN found.title ELSE lost.title END,
      CASE WHEN lost.user_id = \$1 THEN 'FOUND' ELSE 'LOST' END,
      CASE WHEN lost.user_id = \$1 THEN found.location_name ELSE lost.location_name END,
      CASE WHEN lost.user_id = \$1 THEN found_user.name ELSE lost_user.name END
    FROM matches m
    JOIN item_reports lost ON lost.report_id = m.lost_report_id
    JOIN item_reports found ON found.report_id = m.found_report_id
    JOIN users lost_user ON lost_user.user_id = lost.user_id
    JOIN users found_user ON found_user.user_id = found.user_id
    LEFT JOIN groups lost_group ON lost_group.group_id = lost.group_id
    LEFT JOIN groups found_group ON found_group.group_id = found.group_id
    LEFT JOIN communities lost_community ON lost_community.id = lost.community_id
    LEFT JOIN communities found_community ON found_community.id = found.community_id
    WHERE (lost.user_id = \$1 OR found.user_id = \$1)
      AND lost.status = 'OPEN' AND found.status = 'OPEN'
      AND NOT lost_user.suspended AND NOT found_user.suspended
      AND lower(m.status) IN ('pending', 'new', 'viewed', 'claimed')
      AND (NOT COALESCE(lost_group.is_private, FALSE) OR EXISTS (
        SELECT 1 FROM group_members gm
        WHERE gm.group_id = lost.group_id AND gm.user_id = \$1
      ))
      AND (NOT COALESCE(found_group.is_private, FALSE) OR EXISTS (
        SELECT 1 FROM group_members gm
        WHERE gm.group_id = found.group_id AND gm.user_id = \$1
      ))
      AND (lost_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
        SELECT 1 FROM community_members cm
        WHERE cm.community_id = lost.community_id AND cm.user_id = \$1
      ))
      AND (found_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
        SELECT 1 FROM community_members cm
        WHERE cm.community_id = found.community_id AND cm.user_id = \$1
      ))
  ''';

  Future<Map<String, Object?>> listForUser(
    String userId, {
    String? lostItemId,
  }) async {
    final lostItems = await _database.execute(
      '''SELECT lost.report_id::text, lost.title,
          (SELECT COUNT(*)::int
            FROM matches m
            JOIN item_reports found ON found.report_id = m.found_report_id
            LEFT JOIN communities found_community
              ON found_community.id = found.community_id
            LEFT JOIN groups found_group ON found_group.group_id = found.group_id
            WHERE m.lost_report_id = lost.report_id
              AND found.status = 'OPEN' AND lower(m.status) <> 'dismissed'
              AND (NOT COALESCE(found_group.is_private, FALSE) OR EXISTS (
                SELECT 1 FROM group_members gm
                WHERE gm.group_id = found.group_id AND gm.user_id = \$1
              ))
              AND (found_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
                SELECT 1 FROM community_members cm
                WHERE cm.community_id = found.community_id AND cm.user_id = \$1
              ))
          )
        FROM item_reports lost
        LEFT JOIN communities lost_community ON lost_community.id = lost.community_id
        LEFT JOIN groups lost_group ON lost_group.group_id = lost.group_id
        WHERE lost.user_id = \$1 AND lost.type = 'LOST' AND lost.status = 'OPEN'
          AND (lost_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
            SELECT 1 FROM community_members cm
            WHERE cm.community_id = lost.community_id AND cm.user_id = \$1
          ))
          AND (NOT COALESCE(lost_group.is_private, FALSE) OR EXISTS (
            SELECT 1 FROM group_members gm
            WHERE gm.group_id = lost.group_id AND gm.user_id = \$1
          ))
        ORDER BY lost.created_at DESC, lost.report_id''',
      parameters: [userId],
    );
    final matches = await _readMatches(userId, lostItemId: lostItemId);
    return {
      'lostItems': [
        for (final row in lostItems)
          {'id': row[0], 'title': row[1], 'matchCount': row[2]},
      ],
      'matches': matches,
    };
  }

  Future<Map<String, Object?>?> details(String matchId, String userId) async {
    await _database.execute(
      '''UPDATE matches m SET status = 'viewed', updated_at = NOW()
        WHERE m.match_id = \$2 AND lower(m.status) IN ('new', 'pending')
          AND EXISTS (
            SELECT 1 FROM item_reports lost
            JOIN item_reports found ON found.report_id = m.found_report_id
            LEFT JOIN communities lost_community
              ON lost_community.id = lost.community_id
            LEFT JOIN communities found_community
              ON found_community.id = found.community_id
            LEFT JOIN groups lost_group ON lost_group.group_id = lost.group_id
            LEFT JOIN groups found_group ON found_group.group_id = found.group_id
            WHERE lost.report_id = m.lost_report_id AND lost.user_id = \$1
              AND lost.status = 'OPEN' AND found.status = 'OPEN'
              $visibilityFilter
          )''',
      parameters: [userId, matchId],
    );
    final matches = await _readMatches(userId, matchId: matchId);
    return matches.isEmpty ? null : matches.first;
  }

  Future<Map<String, Object?>?> claim(String matchId, String userId) async {
    final result = await _database.execute(
      '''UPDATE matches m SET status = 'claimed', updated_at = NOW()
        WHERE m.match_id = \$2 AND lower(m.status) <> 'dismissed'
          AND EXISTS (
            SELECT 1 FROM item_reports lost
            JOIN item_reports found ON found.report_id = m.found_report_id
            LEFT JOIN communities lost_community
              ON lost_community.id = lost.community_id
            LEFT JOIN communities found_community
              ON found_community.id = found.community_id
            LEFT JOIN groups lost_group ON lost_group.group_id = lost.group_id
            LEFT JOIN groups found_group ON found_group.group_id = found.group_id
            WHERE lost.report_id = m.lost_report_id AND lost.user_id = \$1
              AND lost.status = 'OPEN' AND found.status = 'OPEN'
              $visibilityFilter
          )
        RETURNING m.match_id''',
      parameters: [userId, matchId],
    );
    if (result.isEmpty) return null;
    final matches = await _readMatches(userId, matchId: matchId);
    return matches.isEmpty ? null : matches.first;
  }

  Future<bool> dismiss(String matchId, String userId) async {
    final result = await _database.execute(
      '''UPDATE matches m SET status = 'dismissed', updated_at = NOW()
        WHERE m.match_id = \$2 AND lower(m.status) <> 'dismissed'
          AND EXISTS (
            SELECT 1 FROM item_reports lost
            JOIN item_reports found ON found.report_id = m.found_report_id
            LEFT JOIN communities lost_community
              ON lost_community.id = lost.community_id
            LEFT JOIN communities found_community
              ON found_community.id = found.community_id
            LEFT JOIN groups lost_group ON lost_group.group_id = lost.group_id
            LEFT JOIN groups found_group ON found_group.group_id = found.group_id
            WHERE lost.report_id = m.lost_report_id AND lost.user_id = \$1
              AND lost.status = 'OPEN' AND found.status = 'OPEN'
              $visibilityFilter
          )
        RETURNING m.match_id''',
      parameters: [userId, matchId],
    );
    return result.isNotEmpty;
  }

  Future<List<Map<String, Object?>>> _readMatches(
    String userId, {
    String? lostItemId,
    String? matchId,
  }) async {
    final rows = await _database.execute(
      '''$_matchSelect
        WHERE lost.user_id = \$1 AND lost.status = 'OPEN'
          AND found.status = 'OPEN' AND lower(m.status) <> 'dismissed'
          AND (\$2::uuid IS NULL OR lost.report_id = \$2)
          AND (\$3::uuid IS NULL OR m.match_id = \$3)
          $visibilityFilter
        ORDER BY
          (lost.community_event_id IS NOT NULL
            AND lost.community_event_id = found.community_event_id) DESC NULLS LAST,
          (lost.community_id IS NOT NULL
            AND lost.community_id = found.community_id) DESC NULLS LAST,
          m.similarity_score DESC, m.created_at DESC''',
      parameters: [userId, lostItemId, matchId],
    );
    final matches = [for (final row in rows) _matchMap(row)];
    await _storage.resolveReportPhotos([
      for (final match in matches) ...[
        match['lostItem'] as Map<String, Object?>,
        match['foundItem'] as Map<String, Object?>,
      ],
    ]);
    return matches;
  }

  Map<String, Object?> _matchMap(ResultRow row) {
    final score = (row[1] as num?)?.toDouble();
    return {
      'id': row[0],
      'score': score,
      'similarityScore': score == null ? null : (score * 100).round(),
      'status': row[2],
      'matchReasons': _decodeReasons(row[3]),
      'conversationId': row[4],
      'lostItemId': row[5],
      'foundItemId': row[21],
      'lostItem': _itemMap(row, 5, 'LOST', row[37]),
      'foundItem': _itemMap(row, 21, 'FOUND', row[38]),
      'ownedReportId': row[5],
      'ownedReportTitle': row[6],
      'candidateId': row[21],
      'candidateTitle': row[22],
      'candidateType': 'FOUND',
      'location': row[24],
      'reporter': row[36],
    };
  }

  Map<String, Object?> _itemMap(
    ResultRow row,
    int offset,
    String type,
    Object? photoUrl,
  ) => {
    'id': row[offset],
    'type': type,
    'title': row[offset + 1],
    'createdAt': row[offset + 2]?.toString(),
    'location': row[offset + 3],
    'category': row[offset + 4],
    'description': row[offset + 5],
    'colors': row[offset + 6],
    'occurredOn': row[offset + 7],
    'occurredTime': row[offset + 8]?.toString(),
    'latitude': row[offset + 9],
    'longitude': row[offset + 10],
    'communityId': row[offset + 11],
    'communityName': row[offset + 12],
    'eventId': row[offset + 13],
    'eventTitle': row[offset + 14],
    'reporter': row[offset + 15],
    'photoUrl': photoUrl,
  };

  List<Map<String, Object?>> _decodeReasons(Object? value) {
    if (value == null) return const [];
    final decoded = value is String ? jsonDecode(value) : value;
    if (decoded is! List) {
      throw const FormatException('Match reasons must be a JSON array.');
    }
    return [
      for (final reason in decoded) Map<String, Object?>.from(reason as Map),
    ];
  }

  Future<Map<String, Object?>> getPendingSummary(String userId) async {
    final rows = await _database.execute(
      '''SELECT COUNT(DISTINCT m.match_id)::int
        FROM matches m
        JOIN item_reports lost ON lost.report_id = m.lost_report_id
        JOIN item_reports found ON found.report_id = m.found_report_id
        LEFT JOIN communities lost_community
          ON lost_community.id = lost.community_id
        LEFT JOIN communities found_community
          ON found_community.id = found.community_id
        LEFT JOIN groups lost_group ON lost_group.group_id = lost.group_id
        LEFT JOIN groups found_group ON found_group.group_id = found.group_id
        WHERE (lost.user_id = \$1 OR found.user_id = \$1)
          AND lost.status = 'OPEN' AND found.status = 'OPEN'
          AND lower(m.status) <> 'dismissed'
          AND (NOT COALESCE(lost_group.is_private, FALSE) OR EXISTS (
            SELECT 1 FROM group_members gm
            WHERE gm.group_id = lost.group_id AND gm.user_id = \$1
          ))
          AND (NOT COALESCE(found_group.is_private, FALSE) OR EXISTS (
            SELECT 1 FROM group_members gm
            WHERE gm.group_id = found.group_id AND gm.user_id = \$1
          ))
          AND (lost_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
            SELECT 1 FROM community_members cm
            WHERE cm.community_id = lost.community_id AND cm.user_id = \$1
          ))
          AND (found_community.visibility IS DISTINCT FROM 'private' OR EXISTS (
            SELECT 1 FROM community_members cm
            WHERE cm.community_id = found.community_id AND cm.user_id = \$1
          ))''',
      parameters: [userId],
    );
    return {'count': rows.first[0], 'group': ''};
  }

  Future<List<Map<String, Object?>>> listPending(String userId) async {
    final rows = await _database.execute(
      '''$_personalPendingMatches
        ORDER BY m.similarity_score DESC, m.created_at DESC''',
      parameters: [userId],
    );
    return [
      for (final row in rows)
        {
          'id': row[0],
          'score': row[1],
          'ownedReportId': row[2],
          'ownedReportTitle': row[3],
          'candidateId': row[4],
          'candidateTitle': row[5],
          'candidateType': row[6],
          'location': row[7],
          'reporter': row[8],
        },
    ];
  }
}

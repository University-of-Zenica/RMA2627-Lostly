import 'package:postgres/postgres.dart';

class NotificationRepository {
  NotificationRepository(this._database);

  final Connection _database;

  static const _feed = '''
    FROM (SELECT * FROM notification_feed UNION ALL SELECT * FROM nearby_notification_feed
      UNION ALL SELECT * FROM incident_notification_feed UNION ALL SELECT * FROM warning_notification_feed) n
    LEFT JOIN notification_reads r USING (user_id, notification_key)
    LEFT JOIN user_settings s USING (user_id)
    WHERE n.user_id = \$1 AND CASE n.kind
      WHEN 'match' THEN COALESCE(s.notify_matches, TRUE)
      WHEN 'message' THEN COALESCE(s.notify_messages, TRUE)
      WHEN 'accepted' THEN COALESCE(s.notify_request_status, TRUE)
      WHEN 'rejected' THEN COALESCE(s.notify_request_status, TRUE)
      ELSE TRUE
    END
      AND (n.report_id IS NULL OR NOT EXISTS (
        SELECT 1 FROM item_reports private_report
        JOIN communities private_community
          ON private_community.id = private_report.community_id
        WHERE private_report.report_id = n.report_id
          AND private_community.visibility = 'private'
          AND NOT EXISTS (
            SELECT 1 FROM community_members cm
            WHERE cm.community_id = private_report.community_id AND cm.user_id = \$1
          )
      ))
  ''';

  Future<List<Map<String, Object?>>> list(String userId) async {
    final rows = await _database.execute(
      'SELECT n.notification_key, n.kind, n.report_id, n.title, n.body, '
      'n.created_at, r.notification_key IS NULL, '
      "CASE WHEN n.kind = 'incident' THEN (SELECT review.incident_id "
      'FROM incident_reviews review WHERE review.review_id = '
      "split_part(n.notification_key, ':', 2)::uuid) END $_feed "
      'ORDER BY n.created_at DESC, n.notification_key',
      parameters: [userId],
    );
    return [
      for (final row in rows)
        {
          'id': row[0],
          'kind': row[1],
          'reportId': row[2]?.toString(),
          'title': row[3],
          'body': row[4],
          'createdAt': (row[5]! as DateTime).toIso8601String(),
          'unread': row[6],
          if (row[7] != null) 'incidentId': row[7].toString(),
        },
    ];
  }

  Future<void> markRead(String userId, List<String> keys) async {
    await _database.execute(
      'INSERT INTO notification_reads (user_id, notification_key) '
      'SELECT n.user_id, n.notification_key $_feed '
      'AND n.notification_key = ANY(\$2::text[]) ON CONFLICT DO NOTHING',
      parameters: [userId, keys],
    );
  }
}

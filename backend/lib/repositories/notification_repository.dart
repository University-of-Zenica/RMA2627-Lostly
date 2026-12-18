import 'package:postgres/postgres.dart';

class NotificationRepository {
  NotificationRepository(this._database);

  final Connection _database;

  static const _feed = '''
    FROM (SELECT * FROM notification_feed UNION ALL SELECT * FROM nearby_notification_feed
      UNION ALL SELECT * FROM incident_notification_feed UNION ALL SELECT * FROM warning_notification_feed) n
    LEFT JOIN notification_reads r USING (user_id, notification_key)
    LEFT JOIN user_settings s USING (user_id)
    WHERE CASE n.kind
      WHEN 'match' THEN COALESCE(s.notify_matches, TRUE)
      WHEN 'message' THEN COALESCE(s.notify_messages, TRUE)
      WHEN 'request' THEN COALESCE(s.notify_request_status, TRUE)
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
            WHERE cm.community_id = private_report.community_id AND cm.user_id = n.user_id
          )
      ))
  ''';

  /// What a notification opens: its incident, conversation or match.
  static const _links = '''
    CASE WHEN n.kind = 'incident' THEN (SELECT review.incident_id::text
      FROM incident_reviews review WHERE review.review_id =
      split_part(n.notification_key, ':', 2)::uuid) END AS incident_id,
    CASE WHEN n.kind = 'message' THEN (SELECT m.conversation_id::text
      FROM messages m WHERE m.message_id =
      split_part(n.notification_key, ':', 2)::uuid) END AS conversation_id,
    CASE WHEN n.kind = 'match' THEN split_part(n.notification_key, ':', 2)
      WHEN n.kind IN ('request', 'accepted', 'rejected') THEN
        (SELECT p.match_id::text FROM pickup_requests p WHERE p.request_id =
        split_part(n.notification_key, ':', 2)::uuid) END AS match_id
  ''';

  Future<List<Map<String, Object?>>> list(String userId) async {
    final rows = await _database.execute(
      'SELECT n.notification_key, n.kind, n.report_id, n.title, n.body, '
      'n.created_at, r.notification_key IS NULL, $_links $_feed '
      'AND n.user_id = \$1 ORDER BY n.created_at DESC, n.notification_key',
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
          'incidentId': row[7],
          'conversationId': row[8],
          'matchId': row[9],
        },
    ];
  }

  Future<void> markRead(String userId, List<String> keys) async {
    await _database.execute(
      'INSERT INTO notification_reads (user_id, notification_key) '
      'SELECT n.user_id, n.notification_key $_feed '
      'AND n.user_id = \$1 AND n.notification_key = ANY(\$2::text[]) ON CONFLICT DO NOTHING',
      parameters: [userId, keys],
    );
  }

  Future<void> registerPushToken(String userId, String token) async {
    await _database.execute(
      '''
      INSERT INTO push_tokens (token, user_id) VALUES (\$1, \$2)
      ON CONFLICT (token) DO UPDATE SET user_id = EXCLUDED.user_id,
        registered_at = CASE WHEN push_tokens.user_id = EXCLUDED.user_id
          THEN push_tokens.registered_at ELSE NOW() END
      ''',
      parameters: [token, userId],
    );
  }

  Future<void> removePushToken(String userId, String token) async {
    await _database.execute(
      'DELETE FROM push_tokens WHERE token = \$1 AND user_id = \$2',
      parameters: [token, userId],
    );
  }

  Future<Result> pendingPushes() => _database.execute('''
    WITH feed AS (
      SELECT n.*, $_links $_feed AND r.notification_key IS NULL
      AND (n.kind <> 'message' OR EXISTS (
        SELECT 1 FROM messages m
        JOIN conversations c USING (conversation_id)
        LEFT JOIN matches match ON match.match_id = c.related_match_id
        WHERE m.message_id::text = split_part(n.notification_key, ':', 2)
          AND NOT m.is_read AND NOT EXISTS (
            SELECT 1 FROM item_reports private_report
            JOIN communities community ON community.id = private_report.community_id
            WHERE private_report.report_id IN (
              COALESCE(c.related_item_id, match.found_report_id), match.lost_report_id
            ) AND community.visibility = 'private'
            AND NOT EXISTS (SELECT 1 FROM community_members cm
              WHERE cm.community_id = community.id AND cm.user_id = n.user_id)
          )
      ))
    )
    SELECT t.token, t.user_id, f.notification_key, f.kind, f.title, f.body,
      f.report_id, f.incident_id, f.conversation_id, f.match_id
    FROM feed f JOIN push_tokens t USING (user_id)
    JOIN users u USING (user_id)
    WHERE u.is_active AND NOT u.suspended AND f.created_at >= t.registered_at
      AND NOT EXISTS (SELECT 1 FROM push_deliveries d
        WHERE d.token = t.token AND d.user_id = t.user_id
          AND d.notification_key = f.notification_key
          AND (d.delivered OR d.claimed_at > NOW() - INTERVAL '5 minutes'))
    ORDER BY f.created_at DESC LIMIT 100
    ''');

  Future<bool> claimPush(String token, String userId, String id) async {
    final result = await _database.execute(
      '''
      INSERT INTO push_deliveries (token, user_id, notification_key)
      SELECT token, user_id, \$3 FROM push_tokens WHERE token = \$1 AND user_id = \$2
      ON CONFLICT (token, user_id, notification_key) DO UPDATE SET claimed_at = NOW()
      WHERE NOT push_deliveries.delivered
        AND push_deliveries.claimed_at <= NOW() - INTERVAL '5 minutes'
      RETURNING token
      ''',
      parameters: [token, userId, id],
    );
    return result.isNotEmpty;
  }

  Future<void> completePush(String token, String userId, String id) async {
    await _database.execute(
      '''
      UPDATE push_deliveries SET delivered = TRUE WHERE token = \$1 AND user_id = \$2
        AND notification_key = \$3
      ''',
      parameters: [token, userId, id],
    );
  }

  Future<void> retryPush(String token, String userId, String id) async {
    await _database.execute(
      '''
      DELETE FROM push_deliveries WHERE token = \$1 AND user_id = \$2
        AND notification_key = \$3
      ''',
      parameters: [token, userId, id],
    );
  }
}

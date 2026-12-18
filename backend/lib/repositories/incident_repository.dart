import 'dart:convert';

import 'package:postgres/postgres.dart';

import 'visibility_sql.dart';

/// Safety reports (incidents) that users file about a listing.
class IncidentRepository {
  IncidentRepository(this._database);

  final Connection _database;

  Future<void> createIncident(
    String reportId,
    String userId,
    Map<String, Object?> draft,
  ) async {
    await _database.execute(
      '''WITH incident AS (
        INSERT INTO incidents (incident_id, user_id, report_id, title, type,
          description, location_name, occurred_at, location_lat, location_lng)
        SELECT (d->>'id')::uuid, \$2, r.report_id, r.title, d->>'type',
          d->>'description', d->>'location', (d->>'occurredAt')::timestamptz,
          (d->>'latitude')::numeric, (d->>'longitude')::numeric
        FROM item_reports r LEFT JOIN groups g USING(group_id)
        LEFT JOIN communities community_visibility ON community_visibility.id = r.community_id
        CROSS JOIN (SELECT \$3::jsonb AS d) draft
        WHERE r.report_id = \$1 AND r.status = 'OPEN'
          AND (r.user_id = \$2 OR NOT COALESCE(g.is_private, false)
            OR EXISTS (SELECT 1 FROM group_members gm
              WHERE gm.group_id = r.group_id AND gm.user_id = \$2))
          AND ${communityVisible('community_visibility', 'r', '\$2')}
        ON CONFLICT (incident_id) DO NOTHING
        RETURNING incident_id
      )
      INSERT INTO incident_photos (incident_id, photo_url, position)
      SELECT incident_id, photo, position - 1 FROM incident
      CROSS JOIN jsonb_array_elements_text(\$3::jsonb->'photos')
        WITH ORDINALITY AS evidence(photo, position)''',
      parameters: [reportId, userId, jsonEncode(draft)],
    );
  }

  Future<List<Map<String, Object?>>> incidents(
    String userId, {
    String? id,
    String? reportId,
  }) async {
    final rows = await _database.execute(
      '''SELECT i.incident_id, i.title, i.type, i.description, i.location_name,
        i.occurred_at, i.created_at, i.status, i.report_id, r.type, c.name,
        u.name, u.city, i.location_lat::float8, i.location_lng::float8,
        CASE WHEN \$2::uuid IS NOT NULL THEN ARRAY(SELECT p.photo_url FROM incident_photos p
          WHERE p.incident_id = i.incident_id ORDER BY p.position, p.created_at, p.photo_id) END,
        i.info_request, i.info_reply, i.info_replied_at
      FROM incidents i JOIN users u ON u.user_id = i.user_id
      LEFT JOIN item_reports r ON r.report_id = i.report_id
      LEFT JOIN categories c ON c.category_id = r.category_id
      WHERE i.user_id = \$1 AND (\$2::uuid IS NULL OR i.incident_id = \$2)
        AND (\$3::uuid IS NULL OR i.report_id = \$3)
      ORDER BY i.created_at DESC''',
      parameters: [userId, id, reportId],
    );
    return [
      for (final row in rows)
        {
          'id': row[0].toString(),
          'title': row[1],
          'type': row[2],
          'description': row[3],
          'location': row[4],
          'occurredAt': (row[5] as DateTime?)?.toIso8601String(),
          'createdAt': (row[6] as DateTime).toIso8601String(),
          'status': row[7],
          'reportId': row[8]?.toString(),
          'reportType': row[9],
          'category': row[10],
          'reporter': row[11],
          'city': row[12],
          'latitude': row[13],
          'longitude': row[14],
          'photos': id == null ? const [] : row[15],
          'infoRequest': row[16],
          'infoReply': row[17],
          'infoRepliedAt': (row[18] as DateTime?)?.toIso8601String(),
        },
    ];
  }

  /// Saves the reporter's answer to an administrator's request for more
  /// information and puts the incident back in the review queue.
  Future<bool> replyToIncident(
    String userId,
    String id,
    String message,
  ) async => (await _database.execute(
    "UPDATE incidents SET info_reply = \$3, info_replied_at = NOW(), status = 'OPEN' "
    "WHERE incident_id = \$2 AND user_id = \$1 AND status = 'NEEDS_INFO' "
    'RETURNING incident_id',
    parameters: [userId, id, message],
  )).isNotEmpty;

  Future<bool> flagPotentialTheft({
    required String reportId,
    required String userId,
  }) async {
    final result = await _database.execute(
      'INSERT INTO incidents (user_id, report_id, title, type, description) '
      'SELECT \$2, r.report_id, r.title, \'POTENTIAL_THEFT\', '
      '\'Prijava je označena kao potencijalno ukradena.\' '
      'FROM item_reports r WHERE r.report_id = \$1 AND r.user_id = \$2 '
      'AND r.status = \'OPEN\' AND NOT EXISTS ('
      'SELECT 1 FROM incidents i WHERE i.report_id = r.report_id '
      'AND i.user_id = \$2 AND i.type = \'POTENTIAL_THEFT\' AND i.status IN (\'OPEN\', \'NEEDS_INFO\', \'IN_REVIEW\')) '
      'RETURNING incident_id',
      parameters: [reportId, userId],
    );
    return result.isNotEmpty;
  }
}

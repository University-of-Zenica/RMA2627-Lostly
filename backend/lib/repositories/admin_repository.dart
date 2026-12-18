import 'package:postgres/postgres.dart';

import '../services/media_storage.dart';

/// Text shown to a user whose post was removed after it was flagged.
const flagReasonLabels = {
  'PERSONAL_DATA': 'Lični podaci na fotografiji',
  'FAKE_REPORT': 'Lažna prijava',
  'SPAM': 'Spam',
  'WRONG_CATEGORY': 'Pogrešna kategorija',
  'INAPPROPRIATE_CONTENT': 'Neprimjeren sadržaj',
  'OTHER': 'Ostalo',
};

class AdminRepository {
  AdminRepository(this.db);
  final Connection db;

  Future<Map<String, Object?>?> report(String id) async {
    final rows = await db.execute(
      '''SELECT r.title,r.description,r.type,r.location_name,r.status,u.name,
      ARRAY(SELECT photo_url FROM item_photos WHERE report_id=r.report_id ORDER BY position,created_at)
      FROM item_reports r JOIN users u USING(user_id) WHERE r.report_id=\$1''',
      parameters: [id],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    final photos = [
      for (final path in row[6] as List) <String, Object?>{'photoUrl': path},
    ];
    await MediaStorage.fromEnvironment().resolveReportPhotos(photos);
    return {
      'title': row[0],
      'description': row[1],
      'type': row[2],
      'location': row[3],
      'status': row[4],
      'author': row[5],
      'photos': [
        for (final photo in photos)
          if (photo['photoUrl'] != null) photo['photoUrl'],
      ],
    };
  }

  Future<bool> isAdmin(String id) async => (await db.execute(
    "SELECT 1 FROM users WHERE user_id = \$1 AND is_active AND NOT suspended AND role = 'admin'",
    parameters: [id],
  )).isNotEmpty;

  Future<bool> flag(String id, String user, String reason) async =>
      (await db.execute(
        """INSERT INTO report_flags (report_id, user_id, reason)
      SELECT r.report_id, \$2, \$3 FROM item_reports r JOIN users u USING(user_id)
      LEFT JOIN groups g USING(group_id)
      LEFT JOIN communities c ON c.id = r.community_id
      WHERE r.report_id = \$1 AND r.user_id <> \$2 AND r.status = 'OPEN'
        AND NOT u.suspended
        AND (NOT COALESCE(g.is_private, false) OR EXISTS (
          SELECT 1 FROM group_members gm WHERE gm.group_id = r.group_id AND gm.user_id = \$2))
        AND (c.visibility IS DISTINCT FROM 'private' OR EXISTS (
          SELECT 1 FROM community_members cm WHERE cm.community_id = r.community_id AND cm.user_id = \$2))
      ON CONFLICT DO NOTHING RETURNING flag_id""",
        parameters: [id, user, reason],
      )).isNotEmpty;

  Future<List<Map<String, Object?>>> moderation() async {
    final rows = await db.execute("""
      SELECT r.report_id::text,r.title,r.type,r.description,r.location_name,r.created_at::text,
        u.user_id::text,u.name,f.status,COUNT(*),
        array_agg(f.reason), (SELECT count(*) FROM item_reports p WHERE p.user_id=u.user_id),
        (SELECT count(*) FROM user_warnings w WHERE w.user_id=u.user_id)
      FROM report_flags f JOIN item_reports r USING(report_id) JOIN users u ON u.user_id=r.user_id
      WHERE f.status = 'OPEN' OR NOT EXISTS (
        SELECT 1 FROM report_flags pending WHERE pending.report_id=r.report_id AND pending.status='OPEN')
      GROUP BY r.report_id,u.user_id,f.status ORDER BY max(f.created_at) DESC
    """);
    return [
      for (final r in rows)
        {
          'id': r[0],
          'title': r[1],
          'type': r[2],
          'description': r[3],
          'location': r[4],
          'createdAt': r[5],
          'authorId': r[6],
          'author': r[7],
          'status': r[8],
          'reportCount': r[9],
          'reasons': [
            for (final reason in (r[10] as List).toSet())
              {
                'reason': reason,
                'count': (r[10] as List).where((v) => v == reason).length,
              },
          ],
          'postCount': r[11],
          'warningCount': r[12],
        },
    ];
  }

  Future<bool> moderate(
    String id,
    String admin,
    String action,
    bool warn,
  ) async => db.runTx((tx) async {
    final rows = await tx.execute(
      "SELECT user_id::text FROM item_reports WHERE report_id=\$1 FOR UPDATE",
      parameters: [id],
    );
    if (rows.isEmpty) return false;
    final flags = await tx.execute(
      "UPDATE report_flags SET status='RESOLVED' WHERE report_id=\$1 AND status='OPEN' RETURNING reason",
      parameters: [id],
    );
    if (flags.isEmpty) return false;
    if (action == 'remove') {
      await tx.execute(
        "UPDATE item_reports SET status='CLOSED',closed_reason='MODERATION_REMOVED' WHERE report_id=\$1",
        parameters: [id],
      );
      if (warn) {
        await tx.execute(
          'INSERT INTO user_warnings(user_id,admin_id,reason) VALUES (\$1,\$2,\$3)',
          parameters: [
            rows.first[0],
            admin,
            [
              for (final reason in flags.map((r) => r[0] as String).toSet())
                flagReasonLabels[reason] ?? reason,
            ].join(', '),
          ],
        );
      }
    }
    return true;
  });

  Future<List<Map<String, Object?>>> users() async {
    final rows = await db.execute("""
      SELECT u.user_id::text,u.name,u.email,u.role,u.suspended,
        (SELECT count(*) FROM item_reports r WHERE r.user_id=u.user_id),
        (SELECT count(*) FROM user_warnings w WHERE w.user_id=u.user_id),
        (SELECT count(*) FROM report_flags f JOIN item_reports r USING(report_id) WHERE r.user_id=u.user_id)
      FROM users u WHERE u.is_active ORDER BY lower(u.name)
    """);
    return [
      for (final r in rows)
        {
          'id': r[0],
          'name': r[1],
          'email': r[2],
          'role': r[3],
          'status': r[4] == true
              ? 'SUSPENDED'
              : (r[6] as int) > 0
              ? 'WARNED'
              : 'ACTIVE',
          'postCount': r[5],
          'warningCount': r[6],
          'reportCount': r[7],
        },
    ];
  }

  Future<List<Map<String, Object?>>> userReports(String user) async {
    final rows = await db.execute(
      'SELECT report_id::text,title,type,status,created_at::text FROM item_reports WHERE user_id=\$1 ORDER BY created_at DESC',
      parameters: [user],
    );
    return [
      for (final r in rows)
        {
          'id': r[0],
          'title': r[1],
          'type': r[2],
          'status': r[3],
          'createdAt': r[4],
        },
    ];
  }

  Future<bool> manageUser(
    String id,
    String admin,
    String action,
    String reason,
  ) async {
    final result = action == 'warn'
        ? await db.execute(
            "INSERT INTO user_warnings(user_id,admin_id,reason) SELECT user_id,\$2,\$3 FROM users WHERE user_id=\$1 AND role<>'admin' AND is_active RETURNING warning_id",
            parameters: [id, admin, reason],
          )
        : await db.execute(
            "UPDATE users SET suspended=\$2 WHERE user_id=\$1 AND role<>'admin' AND is_active RETURNING user_id",
            parameters: [id, action == 'suspend'],
          );
    return result.isNotEmpty;
  }

  Future<List<Map<String, Object?>>> incidents([String? id]) async {
    final rows = await db.execute(
      """
      SELECT i.incident_id::text,i.title,i.type,i.description,i.location_name,
        i.occurred_at::text,i.created_at::text,i.status,i.report_id::text,r.type,c.name,
        u.name,u.city,i.location_lat::float8,i.location_lng::float8,
        CASE WHEN \$1::uuid IS NOT NULL THEN ARRAY(SELECT p.photo_url FROM incident_photos p
          WHERE p.incident_id=i.incident_id ORDER BY p.position,p.created_at,p.photo_id) ELSE ARRAY[]::text[] END,
        owner.name,owner.user_id::text,r.status,
        (SELECT count(*) FROM incident_photos p WHERE p.incident_id=i.incident_id),
        (SELECT count(*) FROM incidents prior JOIN item_reports pr ON pr.report_id=prior.report_id WHERE pr.user_id=r.user_id AND prior.created_at<i.created_at),
        (SELECT count(*) FROM incidents prior JOIN item_reports pr ON pr.report_id=prior.report_id WHERE pr.user_id=r.user_id AND prior.created_at<i.created_at AND prior.status='DISMISSED'),
        i.info_request,i.info_reply,i.info_replied_at::text
      FROM incidents i JOIN users u ON u.user_id=i.user_id
      LEFT JOIN item_reports r ON r.report_id=i.report_id
      LEFT JOIN categories c ON c.category_id=r.category_id
      LEFT JOIN users owner ON owner.user_id=r.user_id
      WHERE \$1::uuid IS NULL OR i.incident_id=\$1
      ORDER BY i.created_at DESC
    """,
      parameters: [id],
    );
    return [
      for (final r in rows)
        {
          'id': r[0],
          'title': r[1],
          'type': r[2],
          'description': r[3],
          'location': r[4],
          'occurredAt': r[5],
          'createdAt': r[6],
          'status': r[7],
          'reportId': r[8],
          'reportType': r[9],
          'category': r[10],
          'reporter': r[11],
          'city': r[12],
          'latitude': r[13],
          'longitude': r[14],
          'photos': r[15],
          'author': r[16],
          'authorId': r[17],
          'reportStatus': r[18],
          'photoCount': r[19],
          'priorCount': r[20],
          'priorRejected': r[21],
          'infoRequest': r[22],
          'infoReply': r[23],
          'infoRepliedAt': r[24],
        },
    ];
  }

  Future<bool> review(
    String id,
    String admin,
    String action,
    String reason,
  ) async => db.runTx((tx) async {
    final status = switch (action) {
      'request_info' => 'NEEDS_INFO',
      'dismiss' => 'DISMISSED',
      _ => 'RESOLVED',
    };
    final rows = await tx.execute(
      "UPDATE incidents SET status=\$2 WHERE incident_id=\$1 AND status IN ('OPEN','NEEDS_INFO','IN_REVIEW') RETURNING report_id::text",
      parameters: [id, status],
    );
    if (rows.isEmpty) return false;
    if (action == 'request_info') {
      await tx.execute(
        'UPDATE incidents SET info_request=\$2, info_reply=NULL, '
        'info_replied_at=NULL WHERE incident_id=\$1',
        parameters: [id, reason],
      );
    }
    if ((action == 'stolen' || action == 'remove') && rows.first[0] != null) {
      await tx.execute(
        "UPDATE item_reports SET status='CLOSED',closed_reason=\$2 WHERE report_id=\$1 AND status='OPEN'",
        parameters: [
          rows.first[0],
          action == 'stolen' ? 'STOLEN' : 'MODERATION_REMOVED',
        ],
      );
    }
    await tx.execute(
      'INSERT INTO incident_reviews(incident_id,admin_id,review_note,action) VALUES (\$1,\$2,\$3,\$4)',
      parameters: [id, admin, reason, action],
    );
    return true;
  });
}

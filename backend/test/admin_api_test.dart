import 'dart:convert';
import 'dart:io';

import 'package:lostly_api/backend.dart';
import 'package:lostly_api/models/user.dart';
import 'package:lostly_api/services/jwt_service.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  test(
    'admins review reports and safety incidents and manage users',
    () async {
      final db = await openDatabase();
      addTearDown(db.close);
      final jwt = JwtService('admin integration test signing key');
      final api = createApiHandler(db, jwtService: jwt);

      Future<User> createUser(String role) async {
        final rows = await db.execute(
          r"INSERT INTO users(name,email,password_hash,role) VALUES ($1,gen_random_uuid()::text || '@example.test','fixture',$1) RETURNING user_id",
          parameters: [role],
        );
        return User(
          id: rows.single.first.toString(),
          name: role,
          email: '',
          createdAt: DateTime.now(),
        );
      }

      Future<Response> call(
        String method,
        String path,
        User user, [
        Object? body,
      ]) => Future.value(
        api(
          Request(
            method,
            Uri.parse('http://localhost/api/$path'),
            headers: {
              'authorization':
                  'Bearer ${jwt.issue(user, passwordHash: 'fixture')}',
            },
            body: body == null ? null : jsonEncode(body),
          ),
        ),
      );

      final admin = await createUser('admin');
      final reporter = await createUser('user');
      final owner = await createUser('user');
      final reports = await db.execute(
        r"INSERT INTO item_reports(user_id,category_id,title,type) VALUES ($1,(SELECT category_id FROM categories LIMIT 1),'Admin fixture','FOUND') RETURNING report_id",
        parameters: [owner.id],
      );
      final reportId = reports.single.first.toString();
      addTearDown(() async {
        await db.execute(
          r'DELETE FROM incidents WHERE report_id=$1',
          parameters: [reportId],
        );
        await db.execute(
          r'DELETE FROM report_flags WHERE report_id=$1',
          parameters: [reportId],
        );
        await db.execute(
          r'DELETE FROM user_warnings WHERE user_id=$1',
          parameters: [owner.id],
        );
        await db.execute(
          r'DELETE FROM item_reports WHERE report_id=$1',
          parameters: [reportId],
        );
        await db.execute(
          r'DELETE FROM users WHERE user_id IN ($1,$2,$3)',
          parameters: [admin.id, reporter.id, owner.id],
        );
      });
      expect((await call('GET', 'admin/moderation', reporter)).statusCode, 403);
      expect(
        (await call('GET', 'admin/reports/$reportId', reporter)).statusCode,
        403,
      );
      expect(
        (await call('GET', 'admin/reports/$reportId', admin)).statusCode,
        200,
      );
      expect(
        (await call('POST', 'reports/$reportId/flag', reporter, {
          'reason': 'SPAM',
        })).statusCode,
        201,
      );
      final queue = await call('GET', 'admin/moderation', admin);
      expect(queue.statusCode, 200);
      expect(
        (jsonDecode(await queue.readAsString())['reports'] as List).any(
          (row) => row['id'] == reportId,
        ),
        isTrue,
      );
      expect(
        (await call('POST', 'admin/moderation/$reportId', admin, {
          'action': 'dismiss',
        })).statusCode,
        200,
      );
      expect(
        (await call('POST', 'admin/users/${owner.id}', admin, {
          'action': 'warn',
          'reason': 'SPAM',
        })).statusCode,
        200,
      );
      expect((await call('GET', 'admin/users', admin)).statusCode, 200);
      expect(
        (await call('POST', 'admin/users/${owner.id}', admin, {
          'action': 'suspend',
        })).statusCode,
        200,
      );
      expect((await call('GET', 'users/me/reports', owner)).statusCode, 401);
      expect(
        (await call('POST', 'admin/users/${owner.id}', admin, {
          'action': 'restore',
        })).statusCode,
        200,
      );
      final incidentId = (await db.execute('SELECT gen_random_uuid()'))
          .single
          .first
          .toString();
      expect(
        (await call('POST', 'reports/$reportId/incidents', reporter, {
          'id': incidentId,
          'type': 'ABUSE',
          'description': 'Fixture',
          'photos': [],
          'location': '',
          'occurredAt': '2026-01-01T00:00:00Z',
        })).statusCode,
        201,
      );
      expect((await call('GET', 'admin/incidents', admin)).statusCode, 200);
      expect(
        (await call('GET', 'admin/incidents/$incidentId', admin)).statusCode,
        200,
      );
      expect(
        (await call('POST', 'admin/incidents/$incidentId', admin, {
          'action': 'request_info',
          'reason': 'Provide a photo',
        })).statusCode,
        200,
      );
      expect(
        (await call('POST', 'admin/incidents/$incidentId', admin, {
          'action': 'stolen',
        })).statusCode,
        200,
      );
      expect(
        (await call('GET', 'incidents/$incidentId', reporter)).statusCode,
        200,
      );
    },
    skip: Platform.environment['LOSTLY_TEST_DATABASE'] == '1'
        ? false
        : 'Set LOSTLY_TEST_DATABASE=1 with a migrated, seeded test database',
  );
}

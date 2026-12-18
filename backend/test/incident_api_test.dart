import 'dart:convert';
import 'dart:io';

import 'package:lostly_api/backend.dart';
import 'package:lostly_api/models/user.dart';
import 'package:lostly_api/services/jwt_service.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  test(
    'incident receipt and reviewed notification belong to the reporter',
    () async {
      final db = await openDatabase();
      addTearDown(db.close);
      await db.execute('BEGIN');
      addTearDown(() => db.execute('ROLLBACK'));
      final jwt = JwtService('incident integration test signing key');
      final api = createApiHandler(db, jwtService: jwt);
      Future<User> user(String name) async {
        final rows = await db.execute(
          r"INSERT INTO users(name, email, password_hash) VALUES ($1, gen_random_uuid()::text || '@example.test', 'fixture') RETURNING user_id",
          parameters: [name],
        );
        return User(
          id: rows.single.first.toString(),
          name: name,
          email: '',
          createdAt: DateTime.now(),
        );
      }

      final reporter = await user('Reporter');
      final owner = await user('Owner');
      final report = await db.execute(
        r"INSERT INTO item_reports(user_id, category_id, title, type) VALUES ($1, (SELECT category_id FROM categories LIMIT 1), 'Integration fixture', 'FOUND') RETURNING report_id",
        parameters: [owner.id],
      );
      final reportId = report.single.first.toString();
      final incidentId = (await db.execute('SELECT gen_random_uuid()'))
          .single
          .first
          .toString();
      Future<Response> call(
        String method,
        String path,
        User? user, [
        Object? body,
      ]) async => await api(
        Request(
          method,
          Uri.parse('http://localhost/api/$path'),
          headers: {
            if (user != null)
              'authorization':
                  'Bearer ${jwt.issue(user, passwordHash: 'fixture')}',
          },
          body: body == null ? null : jsonEncode(body),
        ),
      );
      final draft = {
        'id': incidentId,
        'type': 'ABUSE',
        'description': 'Test report',
        'location': '',
        'occurredAt': '2026-01-01T00:00:00Z',
        'photos': [],
      };
      final submitPath = 'reports/$reportId/incidents';
      expect((await call('POST', submitPath, null, draft)).statusCode, 401);
      expect(
        (await call('POST', submitPath, reporter, {
          ...draft,
          'photos': ['AAAA'],
        })).statusCode,
        422,
      );
      for (var attempt = 0; attempt < 2; attempt++) {
        final saved = await call('POST', submitPath, reporter, draft);
        expect(saved.statusCode, 201);
        expect(jsonDecode(await saved.readAsString())['id'], incidentId);
      }
      expect(
        (await call('GET', 'incidents/$incidentId', owner)).statusCode,
        404,
      );
      final history = await call('GET', 'incidents', reporter);
      expect(
        jsonDecode(await history.readAsString())['incidents'],
        hasLength(1),
      );
      await db.execute(
        r'INSERT INTO incident_reviews(incident_id, admin_id) VALUES ($1,$2)',
        parameters: [incidentId, owner.id],
      );
      Future<List<dynamic>> notices(User user) async {
        final response = await call('GET', 'users/me/notifications', user);
        return jsonDecode(await response.readAsString())['notifications']
            as List;
      }

      final notification = (await notices(reporter))
          .singleWhere((n) => n['kind'] == 'incident');
      expect(notification['incidentId'], incidentId);
      expect(notification['reportId'], isNull);
      expect(notification['unread'], isTrue);
      expect(
        (await notices(owner)).where((n) => n['incidentId'] == incidentId),
        isEmpty,
      );
      final mark = {
        'ids': [notification['id']],
      };
      await call('PATCH', 'users/me/notifications', owner, mark);
      expect(
        (await notices(reporter))
            .singleWhere((n) => n['id'] == notification['id'])['unread'],
        isTrue,
      );
      await call('PATCH', 'users/me/notifications', reporter, mark);
      expect(
        (await notices(reporter))
            .singleWhere((n) => n['id'] == notification['id'])['unread'],
        isFalse,
      );
    },
    skip: Platform.environment['LOSTLY_TEST_DATABASE'] == '1'
        ? false
        : 'Set LOSTLY_TEST_DATABASE=1 with a migrated, seeded test database',
  );
}

import 'package:lostly_api/controllers/controller_helpers.dart';
import 'package:lostly_api/middleware/security_middleware.dart';
import 'package:lostly_api/models/user.dart';
import 'package:lostly_api/services/jwt_service.dart';
import 'package:lostly_api/services/password_hasher.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  final echo = const Pipeline()
      .addMiddleware(securityMiddleware())
      .addHandler(
        (request) async =>
            Response.ok('read ${(await request.readAsString()).length}'),
      );

  Request post(String path, {String body = ''}) =>
      Request('POST', Uri.parse('http://localhost/$path'), body: body);

  test('rejects oversized bodies even without a content length', () async {
    final chunked = Request(
      'POST',
      Uri.parse('http://localhost/api/reports'),
      body: Stream.value(List.filled(maxRequestBytes + 1, 32)),
    );
    expect((await echo(chunked)).statusCode, 413);
    expect(
      await (await echo(post('api/reports', body: 'ok'))).readAsString(),
      'read 2',
    );
  });

  test('adds no-sniff and no-store headers', () async {
    final response = await echo(post('api/health'));
    expect(response.headers['x-content-type-options'], 'nosniff');
    expect(response.headers['cache-control'], 'no-store');
  });

  test('limits repeated sign-in attempts per client', () async {
    var now = DateTime.utc(2026, 12, 18);
    final limited = const Pipeline()
        .addMiddleware(
          securityMiddleware(limiter: RateLimiter(clock: () => now)),
        )
        .addHandler((_) => Response.ok(''));
    for (var i = 0; i < 10; i++) {
      expect((await limited(post('api/auth/login'))).statusCode, 200);
    }
    expect((await limited(post('api/auth/login'))).statusCode, 429);
    expect((await limited(post('api/reports'))).statusCode, 200);
    now = now.add(const Duration(minutes: 16));
    expect((await limited(post('api/auth/login'))).statusCode, 200);
  });

  test('recognises image files only', () {
    expect(isImage([0xff, 0xd8, 0xff, ...List.filled(9, 0)]), isTrue);
    expect(isImage([0x89, ...'PNG\r\n\x1a\n'.codeUnits, 0, 0, 0, 0]), isTrue);
    expect(isImage('<html><body>x</body>'.codeUnits), isFalse);
  });

  test('tokens carry a fingerprint of the password they were issued for', () {
    final now = DateTime.utc(2026, 12, 18, 10);
    final jwt = JwtService(
      'a sufficiently long test secret with 32 bytes',
      clock: () => now,
    );
    final hash = PasswordHasher.hash('first password');
    final token = jwt.issue(
      User(
        id: '00000000-0000-4000-8000-000000000001',
        name: 'Test',
        email: 'test@example.test',
        createdAt: now,
      ),
      passwordHash: hash,
    );
    expect(jwt.claims(token)?.password, PasswordHasher.fingerprint(hash));
    expect(
      PasswordHasher.fingerprint(PasswordHasher.hash('first password')),
      isNot(PasswordHasher.fingerprint(hash)),
    );
  });
}

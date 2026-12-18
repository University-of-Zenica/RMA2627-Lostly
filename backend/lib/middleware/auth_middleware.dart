import 'package:shelf/shelf.dart';

import '../services/jwt_service.dart';

/// Rejects requests without a valid token for an active account. A token
/// issued before the account's last password change is no longer accepted.
Middleware authMiddleware(
  JwtService jwtService,
  Future<bool> Function(String userId, String password) isActive,
) =>
    (handler) => (request) async {
      final authorization = request.headers['authorization'] ?? '';
      final claims = authorization.startsWith('Bearer ')
          ? jwtService.claims(authorization.substring(7))
          : null;
      final password = claims?.password;
      if (claims == null ||
          password == null ||
          !await isActive(claims.userId, password)) {
        return Response(
          401,
          body: '{"message":"Potrebna je prijava."}',
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return handler(request.change(context: {'userId': claims.userId}));
    };

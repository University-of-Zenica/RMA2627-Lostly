import 'package:shelf/shelf.dart';

import '../services/jwt_service.dart';

Middleware authMiddleware(JwtService jwtService) =>
    (handler) => (request) {
      final authorization = request.headers['authorization'];
      final token = authorization != null && authorization.startsWith('Bearer ')
          ? authorization.substring(7)
          : '';
      final userId = jwtService.verify(token);
      if (userId == null) {
        return Response(
          401,
          body: '{"message":"Potrebna je prijava."}',
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return handler(request.change(context: {'userId': userId}));
    };

import 'package:shelf_router/shelf_router.dart';
import 'package:shelf/shelf.dart';

import '../controllers/auth_controller.dart';
import '../controllers/catalog_controller.dart';
import '../controllers/health_controller.dart';
import '../controllers/match_controller.dart';
import '../controllers/report_controller.dart';
import '../middleware/auth_middleware.dart';
import '../services/jwt_service.dart';

class ApiRoutes {
  ApiRoutes({
    required this._healthController,
    required this._authController,
    required this._catalogController,
    required this._reportController,
    required this._matchController,
    required this._jwtService,
  });

  final HealthController _healthController;
  final AuthController _authController;
  final CatalogController _catalogController;
  final ReportController _reportController;
  final MatchController _matchController;
  final JwtService _jwtService;

  Router get router {
    final router = Router();
    router.get('/api/health', _healthController.health);
    router.post('/api/auth/register', _authController.register);
    router.post('/api/auth/login', _authController.login);
    router.get('/api/categories', _catalogController.categories);
    router.get('/api/groups', _catalogController.groups);
    router.get('/api/reports', _reportController.list);
    router.get('/api/matches/summary', _matchController.summary);
    router.get('/api/users/me/reports', _protected(_reportController.mine));
    router.get('/api/users/me/summary', _protected(_reportController.summary));
    router.get(
      '/api/reports/<reportId>/matches',
      (request, reportId) => _protected(
        (request) => _reportController.matches(request, reportId),
      )(request),
    );
    router.patch('/api/users/me', _protected(_authController.updateProfile));
    router.patch(
      '/api/reports/<reportId>',
      (request, reportId) => _protected(
        (request) => _reportController.update(request, reportId),
      )(request),
    );
    router.post(
      '/api/reports/<reportId>/close',
      (request, reportId) => _protected(
        (request) => _reportController.close(request, reportId),
      )(request),
    );
    router.post(
      '/api/reports/<reportId>/incident',
      (request, reportId) => _protected(
        (request) => _reportController.flagPotentialTheft(request, reportId),
      )(request),
    );
    return router;
  }

  Handler _protected(Handler handler) =>
      Pipeline().addMiddleware(authMiddleware(_jwtService)).addHandler(handler);
}

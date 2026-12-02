import 'package:shelf_router/shelf_router.dart';

import '../controllers/auth_controller.dart';
import '../controllers/catalog_controller.dart';
import '../controllers/health_controller.dart';
import '../controllers/match_controller.dart';
import '../controllers/report_controller.dart';

class ApiRoutes {
  ApiRoutes({
    required this._healthController,
    required this._authController,
    required this._catalogController,
    required this._reportController,
    required this._matchController,
  });

  final HealthController _healthController;
  final AuthController _authController;
  final CatalogController _catalogController;
  final ReportController _reportController;
  final MatchController _matchController;

  Router get router {
    final router = Router();
    router.get('/api/health', _healthController.health);
    router.post('/api/auth/register', _authController.register);
    router.post('/api/auth/login', _authController.login);
    router.get('/api/categories', _catalogController.categories);
    router.get('/api/groups', _catalogController.groups);
    router.get('/api/reports', _reportController.list);
    router.get('/api/matches/summary', _matchController.summary);
    return router;
  }
}

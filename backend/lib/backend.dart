export 'config/database_connection.dart';
export 'middleware/cors_middleware.dart';
export 'middleware/security_middleware.dart';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import 'controllers/auth_controller.dart';
import 'controllers/admin_controller.dart';
import 'repositories/admin_repository.dart';
import 'controllers/catalog_controller.dart';
import 'controllers/chat_controller.dart';
import 'controllers/community_controller.dart';
import 'controllers/health_controller.dart';
import 'controllers/match_controller.dart';
import 'controllers/notification_controller.dart';
import 'controllers/report_controller.dart';
import 'controllers/user_settings_controller.dart';
import 'middleware/security_middleware.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/chat_repository.dart';
import 'repositories/community_repository.dart';
import 'repositories/incident_repository.dart';
import 'repositories/match_repository.dart';
import 'repositories/notification_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/user_settings_repository.dart';
import 'routes/api_routes.dart';
import 'services/auth_service.dart';
import 'services/jwt_service.dart';
import 'services/media_storage.dart';

Handler createApiHandler(
  Connection database, {
  required JwtService jwtService,
}) {
  final chatRepository = ChatRepository(database);
  final routes = ApiRoutes(
    healthController: HealthController(),
    adminController: AdminController(AdminRepository(database)),
    authController: AuthController(
      AuthService(AuthRepository(database), jwtService),
    ),
    catalogController: CatalogController(CatalogRepository(database)),
    reportController: ReportController(
      ReportRepository(database, MediaStorage.fromEnvironment()),
      IncidentRepository(database),
    ),
    matchController: MatchController(MatchRepository(database), chatRepository),
    notificationController: NotificationController(
      NotificationRepository(database),
    ),
    userSettingsController: UserSettingsController(
      UserSettingsRepository(database),
    ),
    chatController: ChatController(chatRepository),
    communityController: CommunityController(CommunityRepository(database)),
    jwtService: jwtService,
  );
  return const Pipeline()
      .addMiddleware(securityMiddleware())
      .addHandler(routes.handler);
}

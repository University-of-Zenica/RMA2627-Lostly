import 'package:shelf_router/shelf_router.dart';
import 'package:shelf/shelf.dart';

import '../controllers/auth_controller.dart';
import '../controllers/admin_controller.dart';
import '../controllers/catalog_controller.dart';
import '../controllers/chat_controller.dart';
import '../controllers/community_controller.dart';
import '../controllers/health_controller.dart';
import '../controllers/match_controller.dart';
import '../controllers/notification_controller.dart';
import '../controllers/report_controller.dart';
import '../controllers/user_settings_controller.dart';
import '../middleware/auth_middleware.dart';
import '../services/jwt_service.dart';

class ApiRoutes {
  ApiRoutes({
    required this.healthController,
    required this.adminController,
    required this.authController,
    required this.catalogController,
    required this.reportController,
    required this.matchController,
    required this.notificationController,
    required this.userSettingsController,
    required this.chatController,
    required this.communityController,
    required this.jwtService,
  });

  final HealthController healthController;
  final AdminController adminController;
  final AuthController authController;
  final CatalogController catalogController;
  final ReportController reportController;
  final MatchController matchController;
  final NotificationController notificationController;
  final UserSettingsController userSettingsController;
  final ChatController chatController;
  final CommunityController communityController;
  final JwtService jwtService;

  Router get router {
    final router = Router();
    router.get('/api/health', healthController.health);
    router.get(
      '/api/admin/<resource>',
      (request, resource) => _protected(
        (request) => adminController.handle(request, resource),
      )(request),
    );
    router.get(
      '/api/admin/<resource>/<id>',
      (request, resource, id) => _protected(
        (request) => adminController.handle(request, resource, id),
      )(request),
    );
    router.get(
      '/api/admin/users/<id>/reports',
      (request, id) => _protected(
        (request) => adminController.handle(request, 'users', id, 'reports'),
      )(request),
    );
    router.post(
      '/api/admin/<resource>/<id>',
      (request, resource, id) => _protected(
        (request) => adminController.handle(request, resource, id),
      )(request),
    );
    router.post(
      '/api/reports/<id>/flag',
      (request, id) =>
          _protected((request) => adminController.flag(request, id))(request),
    );
    router.post('/api/auth/register', authController.register);
    router.post('/api/auth/login', authController.login);
    router.post('/api/auth/forgot-password', authController.forgotPassword);
    router.get('/api/auth/reset-password', authController.resetPasswordPage);
    router.post('/api/auth/reset-password', authController.resetPassword);
    router.get('/api/categories', catalogController.categories);
    router.get('/api/groups', catalogController.groups);
    router.get('/api/events', _protected(catalogController.events));
    router.get('/api/communities/my', _protected(communityController.my));
    router.get(
      '/api/communities/discover',
      _protected(communityController.discover),
    );
    router.post('/api/communities', _protected(communityController.create));
    router.get(
      '/api/communities/invites/preview/<code>',
      (request, code) => communityController.previewInvite(request, code),
    );
    router.post('/api/communities/join', _protected(communityController.join));
    router.delete(
      '/api/communities/<id>/membership',
      (request, id) => _protected(
        (request) => communityController.leave(request, id),
      )(request),
    );
    router.get(
      '/api/communities/events/<eventId>',
      (request, eventId) => _protected(
        (request) => communityController.eventDetails(request, eventId),
      )(request),
    );
    router.post(
      '/api/communities/<id>/events',
      (request, id) => _protected(
        (request) => communityController.createEvent(request, id),
      )(request),
    );
    router.post(
      '/api/communities/<id>/invites/regenerate',
      (request, id) => _protected(
        (request) => communityController.regenerateInvite(request, id),
      )(request),
    );
    router.get(
      '/api/communities/<id>',
      (request, id) => _protected(
        (request) => communityController.details(request, id),
      )(request),
    );
    router.get(
      '/api/reports',
      (Request request) => request.headers.containsKey('authorization')
          ? _protected(reportController.list)(request)
          : reportController.list(request),
    );
    router.post('/api/reports', _protected(reportController.publish));
    router.get(
      '/api/reports/publication-options',
      _protected(reportController.publicationOptions),
    );
    router.patch(
      '/api/users/me/nearby-location',
      _protected(userSettingsController.updateNearbyLocation),
    );
    router.get('/api/matches/summary', _protected(matchController.summary));
    router.get('/api/matches', _protected(matchController.list));
    router.get(
      '/api/matches/<id>',
      (request, id) => _protected(
        (request) => matchController.details(request, id),
      )(request),
    );
    router.post(
      '/api/matches/<id>/claim',
      (request, id) =>
          _protected((request) => matchController.claim(request, id))(request),
    );
    router.post(
      '/api/matches/<id>/dismiss',
      (request, id) => _protected(
        (request) => matchController.dismiss(request, id),
      )(request),
    );
    router.get('/api/users/me/reports', _protected(reportController.mine));
    router.get('/api/users/me/summary', _protected(reportController.summary));
    router.get(
      '/api/users/me/notifications',
      _protected(notificationController.list),
    );
    router.patch(
      '/api/users/me/notifications',
      _protected(notificationController.markRead),
    );
    router.get(
      '/api/users/me/settings',
      _protected(userSettingsController.get),
    );
    router.get(
      '/api/reports/<reportId>/matches',
      (request, reportId) => _protected(
        (request) => reportController.matches(request, reportId),
      )(request),
    );
    router.patch('/api/users/me', _protected(authController.updateProfile));
    router.delete('/api/users/me', _protected(authController.deleteAccount));
    router.patch(
      '/api/users/me/password',
      _protected(authController.changePassword),
    );
    router.patch(
      '/api/users/me/settings',
      _protected(userSettingsController.update),
    );
    router.patch(
      '/api/reports/<reportId>',
      (request, reportId) => _protected(
        (request) => reportController.update(request, reportId),
      )(request),
    );
    router.post(
      '/api/reports/<reportId>/close',
      (request, reportId) => _protected(
        (request) => reportController.close(request, reportId),
      )(request),
    );
    router.post(
      '/api/reports/<reportId>/incident',
      (request, reportId) => _protected(
        (request) => reportController.flagPotentialTheft(request, reportId),
      )(request),
    );
    router.post(
      '/api/reports/<id>/incidents',
      (Request request, String id) => _protected(
        (request) => reportController.createIncident(request, id),
      )(request),
    );
    router.get('/api/incidents', _protected(reportController.incidents));
    router.post(
      '/api/incidents/<id>/reply',
      (Request request, String id) => _protected(
        (request) => reportController.replyToIncident(request, id),
      )(request),
    );
    router.get(
      '/api/incidents/<id>',
      (Request request, String id) => _protected(
        (request) => reportController.incidents(request, id),
      )(request),
    );
    router.get('/api/conversations', _protected(chatController.list));
    router.post('/api/conversations', _protected(chatController.open));
    router.get(
      '/api/conversations/<id>/messages',
      (request, id) => _protected(
        (request) => chatController.messages(request, id),
      )(request),
    );
    router.post(
      '/api/conversations/<id>/messages',
      (request, id) =>
          _protected((request) => chatController.send(request, id))(request),
    );
    router.get(
      '/api/messages/<id>/image',
      (request, id) =>
          _protected((request) => chatController.image(request, id))(request),
    );
    router.get('/api/conversations/unread', _protected(chatController.unread));
    router.get(
      '/api/reports/<reportId>',
      (request, id) => _protected(
        (request) => reportController.details(request, id),
      )(request),
    );
    router.post(
      '/api/reports/<id>/pickup',
      (request, id) => _protected(
        (request) => reportController.pickup(request, id),
      )(request),
    );
    return router;
  }

  Handler _protected(Handler handler) => Pipeline()
      .addMiddleware(authMiddleware(jwtService, authController.isActive))
      .addHandler(handler);
}

import 'dart:async';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'package:lostly_api/backend.dart';
import 'package:lostly_api/services/jwt_service.dart';

Future<void> main() async {
  final jwtService = JwtService(environmentValue('JWT_SECRET', ''));
  final database = await openDatabase();
  final pushes = PushService(
    NotificationRepository(database),
    environmentValue('FCM_SERVICE_ACCOUNT_JSON', ''),
  );
  if (!isVercelWorker && pushes.enabled) {
    final timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(pushes.dispatch()),
    );
    unawaited(database.closed.then((_) => timer.cancel()));
  }

  var pipeline = const Pipeline();
  if (!isVercelWorker) pipeline = pipeline.addMiddleware(logRequests());
  final handler = pipeline
      .addMiddleware(corsMiddleware())
      .addHandler(
        createApiHandler(database, jwtService: jwtService, pushService: pushes),
      );

  final server = await shelf_io.serve(
    handler,
    isVercelWorker
        ? InternetAddress.loopbackIPv4
        : environmentValue('SERVER_HOST', '0.0.0.0'),
    isVercelWorker ? 0 : int.parse(environmentValue('SERVER_PORT', '8080')),
  );

  stdout.writeln('Lostly API running on port ${server.port}');
  if (isVercelWorker) {
    unawaited(database.closed.then((_) => server.close(force: true)));
  }
}

import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'package:lostly_api/backend.dart';

Future<void> main() async {
  final database = await openDatabase();

  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(corsMiddleware())
      .addHandler(createApiHandler(database));

  final server = await shelf_io.serve(
    handler,
    environmentValue('SERVER_HOST', '0.0.0.0'),
    int.parse(environmentValue('SERVER_PORT', '8080')),
  );

  stdout.writeln('Lostly API running on port ${server.port}');
}

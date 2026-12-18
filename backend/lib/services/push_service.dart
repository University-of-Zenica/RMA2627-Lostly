import 'dart:convert';
import 'dart:io';

import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';

import '../repositories/notification_repository.dart';

class PushService {
  PushService(this._repository, this._credentialsJson);

  final NotificationRepository _repository;
  final String _credentialsJson;
  Future<void>? _running;

  bool get enabled => _credentialsJson.isNotEmpty;

  Middleware get middleware =>
      (handler) => (request) async {
        final response = await handler(request);
        if (response.statusCode >= 200 &&
            response.statusCode < 300 &&
            request.method != 'GET' &&
            request.method != 'HEAD' &&
            request.method != 'OPTIONS') {
          await dispatch();
        }
        return response;
      };

  Future<void> dispatch() async {
    if (!enabled) return;
    while (_running != null) {
      await _running;
    }
    final running = _dispatch();
    _running = running;
    try {
      await running;
    } finally {
      _running = null;
    }
  }

  Future<void> _dispatch() async {
    final elapsed = Stopwatch()..start();
    final baseClient = http.Client();
    http.Client? client;
    try {
      final pending = await _repository.pendingPushes();
      if (pending.isEmpty) return;
      final credentials = jsonDecode(_credentialsJson) as Map<String, dynamic>;
      final project = credentials['project_id'] as String;
      client = await clientViaServiceAccount(
        ServiceAccountCredentials.fromJson(credentials),
        ['https://www.googleapis.com/auth/firebase.messaging'],
        baseClient: baseClient,
      ).timeout(const Duration(seconds: 4));
      final endpoint = Uri.https(
        'fcm.googleapis.com',
        '/v1/projects/$project/messages:send',
      );
      for (final row in pending) {
        if (elapsed.elapsed > const Duration(seconds: 5)) break;
        final token = row[0]! as String;
        final userId = row[1].toString();
        final id = row[2]! as String;
        if (!await _repository.claimPush(token, userId, id)) continue;
        try {
          final response = await client
              .post(
                endpoint,
                headers: {'content-type': 'application/json'},
                body: jsonEncode({
                  'message': {
                    'token': token,
                    'notification': {'title': row[4], 'body': row[5]},
                    'android': {'priority': 'HIGH'},
                    'data': {
                      'id': id,
                      'kind': row[3].toString(),
                      for (final (key, value) in [
                        ('reportId', row[6]),
                        ('incidentId', row[7]),
                        ('conversationId', row[8]),
                        ('matchId', row[9]),
                      ])
                        if (value != null) key: value.toString(),
                    },
                  },
                }),
              )
              .timeout(const Duration(seconds: 3));
          if (response.statusCode == 200) {
            await _repository.completePush(token, userId, id);
            continue;
          }
          final error = jsonDecode(response.body) as Map<String, dynamic>;
          final details = (error['error'] as Map?)?['details'] as List? ?? [];
          if (details.any(
            (detail) => detail is Map && detail['errorCode'] == 'UNREGISTERED',
          )) {
            await _repository.removePushToken(userId, token);
          } else {
            await _repository.retryPush(token, userId, id);
            stderr.writeln('Firebase push failed: HTTP ${response.statusCode}');
          }
        } catch (_) {
          await _repository.retryPush(token, userId, id);
          stderr.writeln('Firebase push delivery failed.');
        }
      }
    } catch (_) {
      stderr.writeln('Firebase push dispatch failed.');
    } finally {
      client?.close();
      baseClient.close();
    }
  }
}

import 'package:shelf/shelf.dart';

import '../repositories/notification_repository.dart';
import 'controller_helpers.dart';

class NotificationController {
  NotificationController(this._repository, {this.pushEnabled = false});

  final NotificationRepository _repository;
  final bool pushEnabled;

  Future<Response> registerPushToken(Request request) =>
      _updatePushToken(request, register: true);

  Future<Response> removePushToken(Request request) =>
      _updatePushToken(request, register: false);

  Future<Response> _updatePushToken(
    Request request, {
    required bool register,
  }) async {
    final token = stringValue((await requestBody(request))?['token']);
    if (token == null || token.length > 4096 || token.contains(RegExp(r'\s'))) {
      return jsonResponse(422, {'message': 'Token nije ispravan.'});
    }
    if (register) {
      if (!pushEnabled) return jsonResponse(200, {'enabled': false});
      await _repository.registerPushToken(userIdOf(request), token);
    } else {
      await _repository.removePushToken(userIdOf(request), token);
    }
    return jsonResponse(200, {'enabled': pushEnabled});
  }

  Future<Response> list(Request request) async {
    final userId = userIdOf(request);
    return jsonResponse(200, {'notifications': await _repository.list(userId)});
  }

  Future<Response> markRead(Request request) async {
    final body = await requestBody(request);
    final keys = body?['ids'];
    if (keys is! List ||
        keys.length > 500 ||
        keys.any((key) => key is! String || key.length > 200)) {
      return jsonResponse(422, {'message': 'Obavijesti nisu ispravne.'});
    }
    await _repository.markRead(userIdOf(request), keys.cast<String>());
    return jsonResponse(200, {});
  }
}

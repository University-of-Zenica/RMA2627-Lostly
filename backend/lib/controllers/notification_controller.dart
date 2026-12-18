import 'package:shelf/shelf.dart';

import '../repositories/notification_repository.dart';
import 'controller_helpers.dart';

class NotificationController {
  NotificationController(this._repository);

  final NotificationRepository _repository;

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

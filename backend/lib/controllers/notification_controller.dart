import 'package:shelf/shelf.dart';

import '../repositories/notification_repository.dart';
import 'controller_helpers.dart';

class NotificationController {
  NotificationController(this._repository);

  final NotificationRepository _repository;

  Future<Response> list(Request request) async {
    final userId = request.context['userId']! as String;
    return jsonResponse(200, {'notifications': await _repository.list(userId)});
  }

  Future<Response> markRead(Request request) async {
    final body = await requestBody(request);
    final keys = body?['ids'];
    if (keys is! List || keys.any((key) => key is! String)) {
      return jsonResponse(422, {'message': 'Obavijesti nisu ispravne.'});
    }
    await _repository.markRead(
      request.context['userId']! as String,
      keys.cast<String>(),
    );
    return jsonResponse(200, {});
  }
}

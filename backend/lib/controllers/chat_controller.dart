import 'package:shelf/shelf.dart';

import '../repositories/chat_repository.dart';
import 'controller_helpers.dart';

class ChatController {
  ChatController(this._repository);

  final ChatRepository _repository;

  Future<Response> list(Request request) async => jsonResponse(200, {
    'conversations': await _repository.conversations(_userId(request)),
  });

  Future<Response> open(Request request) async {
    final matchId = stringValue((await requestBody(request))?['matchId']);
    if (matchId == null || !isUuid(matchId)) return _notFound();

    final userId = _userId(request);
    final id = await _repository.openForMatch(matchId, userId);
    if (id == null) return _notFound();
    final found = await _repository.conversations(userId, conversationId: id);
    return jsonResponse(200, {'conversation': found.first});
  }

  Future<Response> messages(Request request, String id) async {
    final userId = _userId(request);
    if (!await _canAccess(id, userId)) return _notFound();
    return jsonResponse(200, {
      'messages': await _repository.messages(id, userId),
    });
  }

  Future<Response> send(Request request, String id) async {
    final userId = _userId(request);
    if (!await _canAccess(id, userId)) return _notFound();

    final text = stringValue((await requestBody(request))?['text'])?.trim();
    if (text == null || text.isEmpty || text.length > 2000) {
      return jsonResponse(422, {
        'message': 'Poruka mora imati od 1 do 2000 znakova.',
      });
    }
    await _repository.send(id, userId, text);
    return jsonResponse(201, {'sent': true});
  }

  String _userId(Request request) => request.context['userId']! as String;

  Future<bool> _canAccess(String id, String userId) async =>
      isUuid(id) && await _repository.isMember(id, userId);

  Response _notFound() =>
      jsonResponse(404, {'message': 'Razgovor nije pronađen.'});
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';

import '../repositories/chat_repository.dart';
import 'controller_helpers.dart';

class ChatController {
  ChatController(this._repository);

  final ChatRepository _repository;

  Future<Response> list(Request request) async => jsonResponse(200, {
    'conversations': await _repository.conversations(userIdOf(request)),
  });

  Future<Response> unread(Request request) async => jsonResponse(200, {
    'count': await _repository.unreadCount(userIdOf(request)),
  });

  Future<Response> open(Request request) async {
    final matchId = stringValue((await requestBody(request))?['matchId']);
    if (matchId == null || !isUuid(matchId)) return _notFound();

    final userId = userIdOf(request);
    final id = await _repository.openForMatch(matchId, userId);
    if (id == null) return _notFound();
    final found = await _repository.conversations(userId, conversationId: id);
    return jsonResponse(200, {'conversation': found.first});
  }

  Future<Response> messages(Request request, String id) async {
    final userId = userIdOf(request);
    if (!await _canAccess(id, userId)) return _notFound();
    return jsonResponse(200, {
      'messages': await _repository.messages(id, userId),
    });
  }

  Future<Response> send(Request request, String id) async {
    final userId = userIdOf(request);
    if (!await _canAccess(id, userId)) return _notFound();

    final body = await requestBody(request);
    final text = stringValue(body?['text'])?.trim() ?? '';
    final Uint8List? image;
    try {
      final encoded = stringValue(body?['image']);
      image = encoded == null ? null : base64Decode(encoded);
    } on FormatException {
      return jsonResponse(422, {'message': 'Slika nije ispravna.'});
    }
    if ((text.isEmpty && image == null) || text.length > 2000) {
      return jsonResponse(422, {
        'message': 'Poruka mora imati od 1 do 2000 znakova.',
      });
    }
    if (image != null && image.length > 3 * 1024 * 1024) {
      return jsonResponse(422, {'message': 'Slika smije imati najviše 3 MB.'});
    }
    if (image != null && !isImage(image)) {
      return jsonResponse(422, {'message': 'Slika nije ispravna.'});
    }
    await _repository.send(id, userId, text, image);
    return jsonResponse(201, {'sent': true});
  }

  Future<Response> image(Request request, String messageId) async {
    final bytes = isUuid(messageId)
        ? await _repository.image(messageId, userIdOf(request))
        : null;
    if (bytes == null) {
      return jsonResponse(404, {'message': 'Slika nije pronađena.'});
    }
    return Response.ok(
      bytes,
      headers: {'content-type': 'application/octet-stream'},
    );
  }

  Future<bool> _canAccess(String id, String userId) async =>
      isUuid(id) && await _repository.isMember(id, userId);

  Response _notFound() =>
      jsonResponse(404, {'message': 'Razgovor nije pronađen.'});
}

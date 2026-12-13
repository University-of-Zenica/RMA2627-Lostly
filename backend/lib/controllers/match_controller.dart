import 'package:shelf/shelf.dart';

import '../repositories/chat_repository.dart';
import '../repositories/match_repository.dart';
import 'controller_helpers.dart';

class MatchController {
  MatchController(this._repository, this._chatRepository);

  final MatchRepository _repository;
  final ChatRepository _chatRepository;

  Future<Response> summary(Request request) async {
    final userId = request.context['userId']! as String;
    return jsonResponse(200, await _repository.getPendingSummary(userId));
  }

  Future<Response> list(Request request) async {
    final userId = request.context['userId']! as String;
    final lostItemId = request.url.queryParameters['lost_item_id'];
    if (lostItemId != null && !isUuid(lostItemId)) {
      return jsonResponse(422, {'message': 'Prijava nije ispravna.'});
    }
    return jsonResponse(
      200,
      await _repository.listForUser(userId, lostItemId: lostItemId),
    );
  }

  Future<Response> details(Request request, String id) async {
    if (!isUuid(id)) return _notFound();
    final match = await _repository.details(
      id,
      request.context['userId']! as String,
    );
    return match == null ? _notFound() : jsonResponse(200, {'match': match});
  }

  Future<Response> claim(Request request, String id) async {
    if (!isUuid(id)) return _notFound();
    final userId = request.context['userId']! as String;
    final match = await _repository.claim(id, userId);
    if (match == null) return _notFound();

    final conversationId = await _chatRepository.openForMatch(id, userId);
    if (conversationId == null) return _notFound();
    return jsonResponse(200, {
      'match': {...match, 'conversationId': conversationId},
      'conversationId': conversationId,
    });
  }

  Future<Response> dismiss(Request request, String id) async {
    if (!isUuid(id) ||
        !await _repository.dismiss(id, request.context['userId']! as String)) {
      return _notFound();
    }
    return jsonResponse(200, {'dismissed': true});
  }

  Response _notFound() =>
      jsonResponse(404, {'message': 'Poklapanje nije pronađeno.'});
}

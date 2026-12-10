import 'package:shelf/shelf.dart';

import '../repositories/match_repository.dart';
import 'controller_helpers.dart';

class MatchController {
  MatchController(this._repository);

  final MatchRepository _repository;

  Future<Response> summary(Request request) async {
    final userId = request.context['userId']! as String;
    return jsonResponse(200, await _repository.getPendingSummary(userId));
  }

  Future<Response> list(Request request) async {
    final userId = request.context['userId']! as String;
    return jsonResponse(200, {
      'matches': await _repository.listPending(userId),
    });
  }
}

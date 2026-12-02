import 'package:shelf/shelf.dart';

import '../repositories/match_repository.dart';
import 'controller_helpers.dart';

class MatchController {
  MatchController(this._repository);

  final MatchRepository _repository;

  Future<Response> summary(Request request) async =>
      jsonResponse(200, await _repository.getPendingSummary());
}

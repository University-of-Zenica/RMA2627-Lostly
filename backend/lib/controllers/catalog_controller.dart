import 'package:shelf/shelf.dart';

import '../repositories/catalog_repository.dart';
import 'controller_helpers.dart';

class CatalogController {
  CatalogController(this._repository);

  final CatalogRepository _repository;

  Future<Response> categories(Request request) async =>
      jsonResponse(200, {'categories': await _repository.getCategories()});

  Future<Response> events(Request request) async {
    final userId = request.context['userId']! as String;
    return jsonResponse(200, {
      'events': await _repository.getActiveEvents(userId),
    });
  }

  Future<Response> groups(Request request) async =>
      jsonResponse(200, {'groups': await _repository.getPublicGroups()});
}

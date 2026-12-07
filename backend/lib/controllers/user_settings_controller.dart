import 'package:shelf/shelf.dart';

import '../models/user_settings.dart';
import '../repositories/user_settings_repository.dart';
import 'controller_helpers.dart';

class UserSettingsController {
  UserSettingsController(this._repository);

  final UserSettingsRepository _repository;

  Future<Response> updateNearbyLocation(Request request) async {
    final body = await requestBody(request);
    final latitude = body?['latitude'];
    final longitude = body?['longitude'];
    if (latitude is! num ||
        !latitude.isFinite ||
        latitude.abs() > 90 ||
        longitude is! num ||
        !longitude.isFinite ||
        longitude.abs() > 180) {
      return jsonResponse(422, {'message': 'Lokacija nije ispravna.'});
    }
    await _repository.updateNearbyLocation(
      request.context['userId']! as String,
      latitude.toDouble(),
      longitude.toDouble(),
    );
    return jsonResponse(200, {});
  }

  Future<Response> get(Request request) async {
    final userId = request.context['userId']! as String;
    final settings = await _repository.get(userId);
    return jsonResponse(200, {'settings': settings.toJson()});
  }

  Future<Response> update(Request request) async {
    final body = await requestBody(request);
    if (body == null ||
        body['notifyMatches'] is! bool ||
        body['notifyMessages'] is! bool ||
        body['notifyRequestStatus'] is! bool ||
        body['notifyNearbyItems'] is! bool ||
        !const ['while_using', 'never'].contains(body['locationMode']) ||
        !const ['system', 'light', 'dark'].contains(body['themeMode']) ||
        !const ['bs', 'en'].contains(body['language'])) {
      return jsonResponse(422, {'message': 'Postavke nisu ispravne.'});
    }

    final settings = UserSettings(
      notifyMatches: body['notifyMatches']! as bool,
      notifyMessages: body['notifyMessages']! as bool,
      notifyRequestStatus: body['notifyRequestStatus']! as bool,
      notifyNearbyItems: body['notifyNearbyItems']! as bool,
      locationMode: body['locationMode']! as String,
      themeMode: body['themeMode']! as String,
      language: body['language']! as String,
    );
    final userId = request.context['userId']! as String;
    final updated = await _repository.update(userId, settings);
    return jsonResponse(200, {'settings': updated.toJson()});
  }
}

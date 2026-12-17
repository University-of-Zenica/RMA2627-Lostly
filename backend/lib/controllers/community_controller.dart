import 'package:shelf/shelf.dart';

import '../repositories/community_repository.dart';
import 'controller_helpers.dart';

class CommunityController {
  CommunityController(this._repository);

  final CommunityRepository _repository;

  Future<Response> my(Request request) async => jsonResponse(200, {
    'communities': await _repository.myCommunities(
      request.context['userId']! as String,
    ),
  });

  Future<Response> discover(Request request) async => jsonResponse(200, {
    'communities': await _repository.discover(
      request.context['userId']! as String,
    ),
  });

  Future<Response> create(Request request) async {
    final body = await requestBody(request);
    final name = stringValue(body?['name'])?.trim();
    final category = stringValue(body?['category']);
    final visibility = stringValue(body?['visibility']);
    final rawEvent = body?['event'];
    if (name == null ||
        name.isEmpty ||
        name.length > 120 ||
        !const {
          'school',
          'university',
          'concert',
          'travel',
          'other',
        }.contains(category) ||
        !const {'public', 'private'}.contains(visibility)) {
      return jsonResponse(422, {'message': 'Provjerite podatke zajednice.'});
    }

    Map<String, Object?>? event;
    if (rawEvent != null) {
      event = _parseEvent(rawEvent);
      if (event == null) {
        return jsonResponse(422, {'message': 'Provjerite podatke događaja.'});
      }
    }

    final community = await _repository.create(
      request.context['userId']! as String,
      {
        'name': name,
        'category': category!,
        'visibility': visibility!,
        'event': event,
      },
    );
    return jsonResponse(201, community!);
  }

  Future<Response> details(Request request, String id) async {
    if (!isUuid(id)) return jsonResponse(400, {'message': 'Neispravan ID.'});
    final result = await _repository.details(
      id,
      request.context['userId']! as String,
    );
    return result == null
        ? jsonResponse(404, {'message': 'Zajednica nije pronađena.'})
        : jsonResponse(200, result);
  }

  Future<Response> createEvent(Request request, String id) async {
    if (!isUuid(id)) return jsonResponse(400, {'message': 'Neispravan ID.'});
    final event = _parseEvent(await requestBody(request));
    if (event == null) {
      return jsonResponse(422, {'message': 'Provjerite podatke događaja.'});
    }
    final result = await _repository.createEvent(
      id,
      request.context['userId']! as String,
      event,
    );
    return result == null
        ? jsonResponse(404, {'message': 'Zajednica nije pronađena.'})
        : jsonResponse(201, {'event': result});
  }

  Future<Response> eventDetails(Request request, String eventId) async {
    if (!isUuid(eventId)) {
      return jsonResponse(400, {'message': 'Neispravan ID događaja.'});
    }
    final result = await _repository.eventDetails(
      eventId,
      request.context['userId']! as String,
    );
    return result == null
        ? jsonResponse(404, {'message': 'Događaj nije pronađen.'})
        : jsonResponse(200, {'event': result});
  }

  Future<Response> previewInvite(Request request, String code) async {
    if (!RegExp(r'^[A-Za-z0-9]{7}$').hasMatch(code)) {
      return jsonResponse(400, {'message': 'Kod mora imati 7 znakova.'});
    }
    final result = await _repository.previewInvite(code);
    return result == null
        ? jsonResponse(404, {'message': 'Pozivni kod nije važeći.'})
        : jsonResponse(200, result);
  }

  Future<Response> join(Request request) async {
    final body = await requestBody(request);
    final inviteCode = stringValue(body?['invite_code'])?.trim();
    final communityId = stringValue(body?['community_id'])?.trim();
    if ((inviteCode == null) == (communityId == null) ||
        (inviteCode != null &&
            !RegExp(r'^[A-Za-z0-9]{7}$').hasMatch(inviteCode)) ||
        (communityId != null && !isUuid(communityId))) {
      return jsonResponse(422, {
        'message': 'Pošaljite važeći invite_code ili community_id.',
      });
    }
    final result = await _repository.join(
      request.context['userId']! as String,
      inviteCode: inviteCode,
      communityId: communityId,
    );
    return result == null
        ? jsonResponse(404, {
            'message': 'Poziv ili javna zajednica nisu pronađeni.',
          })
        : jsonResponse(200, result);
  }

  Future<Response> leave(Request request, String id) async {
    if (!isUuid(id)) return jsonResponse(400, {'message': 'Neispravan ID.'});
    await _repository.leave(id, request.context['userId']! as String);
    return Response(204);
  }

  Future<Response> regenerateInvite(Request request, String id) async {
    if (!isUuid(id)) return jsonResponse(400, {'message': 'Neispravan ID.'});
    final invite = await _repository.regenerateInvite(
      id,
      request.context['userId']! as String,
    );
    return invite == null
        ? jsonResponse(404, {
            'message':
                'Zajednica nije pronađena ili nemate administratorska prava.',
          })
        : jsonResponse(201, {'invite': invite});
  }

  Map<String, Object?>? _parseEvent(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    final title = stringValue(value['title'])?.trim();
    final locationText = value['locationText'];
    final latitude = value['latitude'];
    final longitude = value['longitude'];
    final radius = value['radiusMeters'];
    final startsAt = value['startsAt'] is String
        ? DateTime.tryParse(value['startsAt'] as String)?.toUtc()
        : null;
    final endsAt = value['endsAt'] is String
        ? DateTime.tryParse(value['endsAt'] as String)?.toUtc()
        : null;
    if (title == null ||
        title.isEmpty ||
        title.length > 150 ||
        (locationText != null &&
            (locationText is! String || locationText.length > 250)) ||
        (latitude == null) != (longitude == null) ||
        (latitude != null &&
            (latitude is! num ||
                !latitude.isFinite ||
                latitude < -90 ||
                latitude > 90)) ||
        (longitude != null &&
            (longitude is! num ||
                !longitude.isFinite ||
                longitude < -180 ||
                longitude > 180)) ||
        (radius != null && (radius is! int || radius < 50 || radius > 10000)) ||
        startsAt == null ||
        endsAt == null ||
        endsAt.isBefore(startsAt)) {
      return null;
    }
    return {
      'title': title,
      'locationText': locationText,
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radius,
      'startsAt': startsAt,
      'endsAt': endsAt,
    };
  }
}

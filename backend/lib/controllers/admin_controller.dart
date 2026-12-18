import 'package:shelf/shelf.dart';

import '../repositories/admin_repository.dart';
import 'controller_helpers.dart';

class AdminController {
  AdminController(this.repository);
  final AdminRepository repository;

  Future<Response> flag(Request request, String id) async {
    final body = await requestBody(request);
    final reason = body?['reason'];
    if (!isUuid(id) ||
        !const {
          'PERSONAL_DATA',
          'FAKE_REPORT',
          'SPAM',
          'WRONG_CATEGORY',
          'INAPPROPRIATE_CONTENT',
          'OTHER',
        }.contains(reason)) {
      return jsonResponse(422, {});
    }
    final saved = await repository.flag(
      id,
      request.context['userId']! as String,
      reason as String,
    );
    return jsonResponse(saved ? 201 : 409, {'flagged': saved});
  }

  Future<Response> handle(
    Request request,
    String resource, [
    String? id,
    String? detail,
  ]) async {
    final admin = request.context['userId']! as String;
    if (!await repository.isAdmin(admin)) return jsonResponse(403, {});
    if (id != null && !isUuid(id)) return jsonResponse(404, {});
    if (request.method == 'GET') {
      if (resource == 'reports' && id != null) {
        final report = await repository.report(id);
        return report == null
            ? jsonResponse(404, {})
            : jsonResponse(200, report);
      }
      if (resource == 'moderation') {
        return jsonResponse(200, {'reports': await repository.moderation()});
      }
      if (resource == 'users') {
        if (detail == 'reports' && id != null) {
          return jsonResponse(200, {
            'reports': await repository.userReports(id),
          });
        }
        return jsonResponse(200, {'users': await repository.users()});
      }
      if (resource == 'incidents') {
        final incidents = await repository.incidents(id);
        if (id == null) return jsonResponse(200, {'incidents': incidents});
        return incidents.isEmpty
            ? jsonResponse(404, {})
            : jsonResponse(200, {'incident': incidents.single});
      }
    }
    if (request.method != 'POST' || id == null) return jsonResponse(404, {});
    final body = await requestBody(request);
    final action = body?['action'];
    final reason = body?['reason'];
    if (action is! String ||
        (reason != null && (reason is! String || reason.length > 2000))) {
      return jsonResponse(422, {});
    }
    final note = (reason as String?)?.trim() ?? '';
    if (note.isEmpty &&
        ((resource == 'incidents' && action == 'request_info') ||
            (resource == 'users' && action == 'warn'))) {
      return jsonResponse(422, {'message': 'Unesite poruku.'});
    }
    final bool saved;
    if (resource == 'moderation' &&
        const {'dismiss', 'remove'}.contains(action)) {
      saved = await repository.moderate(
        id,
        admin,
        action,
        body?['warn'] == true,
      );
    } else if (resource == 'users' &&
        const {'warn', 'suspend', 'restore'}.contains(action)) {
      saved = await repository.manageUser(
        id,
        admin,
        action,
        note.isEmpty ? 'Upozorenje administratora' : note,
      );
    } else if (resource == 'incidents' &&
        const {
          'stolen',
          'request_info',
          'remove',
          'dismiss',
        }.contains(action)) {
      saved = await repository.review(
        id,
        admin,
        action,
        note.isEmpty ? action : note,
      );
    } else {
      return jsonResponse(422, {});
    }
    return jsonResponse(saved ? 200 : 409, {
      'updated': saved,
      if (!saved)
        'message':
            'Ova stavka je već obrađena. Osvježite listu i pokušajte ponovo.',
    });
  }
}

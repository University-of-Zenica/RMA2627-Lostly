import 'package:shelf/shelf.dart';

import '../services/auth_service.dart';
import 'controller_helpers.dart';

class AuthController {
  AuthController(this._authService);

  final AuthService _authService;

  Future<Response> register(Request request) async {
    final body = await requestBody(request);
    if (body == null) {
      return jsonResponse(400, {'message': 'Neispravan zahtjev.'});
    }

    final name = stringValue(body['name'])?.trim();
    final email = stringValue(body['email'])?.trim().toLowerCase();
    final password = stringValue(body['password']);
    if (name == null ||
        name.length < 2 ||
        name.length > 100 ||
        email == null ||
        !isValidEmail(email) ||
        password == null ||
        password.length < 8) {
      return jsonResponse(422, {
        'message': 'Unesite ime, ispravnu email adresu i lozinku od najmanje 8 znakova.',
      });
    }

    final user = await _authService.register(
      name: name,
      email: email,
      password: password,
    );
    if (user == null) {
      return jsonResponse(409, {
        'message': 'Račun s ovom email adresom već postoji.',
      });
    }
    return jsonResponse(201, {
      'user': user.toJson(),
      'token': _authService.issueToken(user),
    });
  }

  Future<Response> login(Request request) async {
    final body = await requestBody(request);
    if (body == null) {
      return jsonResponse(400, {'message': 'Neispravan zahtjev.'});
    }

    final email = stringValue(body['email'])?.trim().toLowerCase();
    final password = stringValue(body['password']);
    if (email == null || !isValidEmail(email) || password == null) {
      return jsonResponse(422, {
        'message': 'Unesite ispravnu email adresu i lozinku.',
      });
    }

    final user = await _authService.login(email: email, password: password);
    if (user == null) {
      return jsonResponse(401, {
        'message': 'Email adresa ili lozinka nisu ispravni.',
      });
    }
    return jsonResponse(200, {
      'user': user.toJson(),
      'token': _authService.issueToken(user),
    });
  }

  Future<Response> updateProfile(Request request) async {
    final body = await requestBody(request);
    final name = stringValue(body?['name'])?.trim();
    if (name == null || name.length < 2 || name.length > 100) {
      return jsonResponse(422, {'message': 'Unesite ime od 2 do 100 znakova.'});
    }

    final userId = request.context['userId']! as String;
    final user = await _authService.updateName(userId, name);
    if (user == null) {
      return jsonResponse(404, {'message': 'Korisnik nije pronađen.'});
    }
    return jsonResponse(200, {'user': user.toJson()});
  }
}

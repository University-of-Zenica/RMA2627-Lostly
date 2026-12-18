import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../services/auth_service.dart';
import 'controller_helpers.dart';
import 'reset_password_page.dart';

class AuthController {
  AuthController(this._authService);

  final AuthService _authService;

  Future<bool> isActive(String userId, String password) =>
      _authService.isActive(userId, password);

  Future<Response> deleteAccount(Request request) async {
    final body = await requestBody(request);
    final password = stringValue(body?['password']);
    final userId = userIdOf(request);
    if (password == null ||
        !await _authService.deleteAccount(userId, password)) {
      return jsonResponse(422, {'message': 'Lozinka nije ispravna.'});
    }
    return jsonResponse(200, {});
  }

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
        password.length < 8 ||
        password.length > 128) {
      return jsonResponse(422, {
        'message': 'Unesite ime, ispravnu email adresu i lozinku od najmanje 8 znakova.',
      });
    }

    final session = await _authService.register(
      name: name,
      email: email,
      password: password,
    );
    if (session == null) {
      return jsonResponse(409, {
        'message': 'Račun s ovom email adresom već postoji.',
      });
    }
    return jsonResponse(201, {
      'user': session.user.toJson(),
      'token': session.token,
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

    final session = await _authService.login(email: email, password: password);
    if (session == null) {
      return jsonResponse(401, {
        'message': 'Email adresa ili lozinka nisu ispravni.',
      });
    }
    return jsonResponse(200, {
      'user': session.user.toJson(),
      'token': session.token,
    });
  }

  Future<Response> forgotPassword(Request request) async {
    final body = await requestBody(request);
    final email = stringValue(body?['email'])?.trim().toLowerCase();
    if (email == null || !isValidEmail(email)) {
      return jsonResponse(422, {'message': 'Unesite ispravnu email adresu.'});
    }

    await _authService.requestPasswordReset(email);
    return jsonResponse(200, {
      'message': 'Ako račun postoji, poslali smo vam link na email.',
    });
  }

  Response resetPasswordPage(Request request) =>
      htmlResponse(resetPasswordForm);

  Future<Response> resetPassword(Request request) async {
    // Email i token su u linku, a nova lozinka dolazi iz forme.
    final link = request.url.queryParameters;
    final form = Uri.splitQueryString(await request.readAsString());
    final password = form['password'] ?? '';
    if (password.length < 8 || password.length > 128) {
      return htmlResponse(
        '<p>Lozinka mora imati od 8 do 128 znakova.</p>$resetPasswordForm',
        statusCode: 422,
      );
    }

    final changed = await _authService.resetPassword(
      email: link['email'] ?? '',
      token: link['token'] ?? '',
      newPassword: password,
    );
    if (!changed) {
      return htmlResponse(
        '<p>Link je istekao ili nije ispravan. Zatražite novi.</p>',
        statusCode: 400,
      );
    }
    return htmlResponse(
      '<p>Lozinka je promijenjena. Prijavite se u aplikaciji.</p>',
    );
  }

  Future<Response> updateProfile(Request request) async {
    final body = await requestBody(request);
    final name = stringValue(body?['name'])?.trim();
    final phone = stringValue(body?['phone'])?.trim();
    final city = stringValue(body?['city'])?.trim();
    final avatar = body?['avatar'];
    if (name == null ||
        name.length < 2 ||
        name.length > 100 ||
        (phone != null && phone.length > 30) ||
        (city != null && city.length > 100) ||
        (avatar != null && !_validAvatar(avatar))) {
      return jsonResponse(422, {
        'message': 'Provjerite ime, broj telefona i grad.',
      });
    }

    final userId = userIdOf(request);
    final user = await _authService.updateProfile(
      userId: userId,
      name: name,
      phone: phone?.isEmpty == true ? null : phone,
      city: city?.isEmpty == true ? null : city,
      avatar: avatar as String?,
    );
    if (user == null) {
      return jsonResponse(404, {'message': 'Korisnik nije pronađen.'});
    }
    return jsonResponse(200, {'user': user.toJson()});
  }

  Future<Response> changePassword(Request request) async {
    final body = await requestBody(request);
    final currentPassword = stringValue(body?['currentPassword']);
    final newPassword = stringValue(body?['newPassword']);
    if (currentPassword == null ||
        newPassword == null ||
        newPassword.length < 8 ||
        newPassword.length > 128) {
      return jsonResponse(422, {
        'message': 'Nova lozinka mora imati najmanje 8 znakova.',
      });
    }

    final userId = userIdOf(request);
    final token = await _authService.changePassword(
      userId: userId,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (token == null) {
      return jsonResponse(422, {'message': 'Trenutna lozinka nije ispravna.'});
    }
    return jsonResponse(200, {
      'message': 'Lozinka je promijenjena.',
      'token': token,
    });
  }
}

bool _validAvatar(Object avatar) {
  if (avatar is! String || avatar.length > 350000) return false;
  try {
    final bytes = base64Decode(avatar);
    return bytes.length >= 8 &&
        ((bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) ||
            (bytes[0] == 0x89 &&
                bytes[1] == 0x50 &&
                bytes[2] == 0x4e &&
                bytes[3] == 0x47));
  } on FormatException {
    return false;
  }
}

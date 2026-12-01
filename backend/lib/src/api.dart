import 'dart:convert';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'password_hasher.dart';

class LostlyApi {
  LostlyApi(this._database);

  final Connection _database;

  Router get router {
    final router = Router();
    router.get('/api/health', _health);
    router.post('/api/auth/register', _register);
    router.post('/api/auth/login', _login);
    router.get('/api/categories', _categories);
    router.get('/api/groups', _groups);
    router.get('/api/reports', _reports);
    router.get('/api/matches/summary', _matchSummary);
    return router;
  }

  Response _health(Request request) => _json(200, {'status': 'ok'});

  Future<Response> _register(Request request) async {
    final body = await _requestBody(request);
    if (body == null) return _json(400, {'message': 'Neispravan zahtjev.'});

    final name = _stringValue(body['name'])?.trim();
    final email = _stringValue(body['email'])?.trim().toLowerCase();
    final password = _stringValue(body['password']);
    if (name == null ||
        name.length < 2 ||
        name.length > 100 ||
        email == null ||
        !_isValidEmail(email) ||
        password == null ||
        password.length < 8) {
      return _json(422, {
        'message': 'Unesite ime, ispravnu email adresu i lozinku od najmanje 8 znakova.',
      });
    }

    final result = await _database.execute(
      'INSERT INTO users (name, email, password_hash) '
      'VALUES (\$1, \$2, \$3) ON CONFLICT DO NOTHING '
      'RETURNING user_id, name, email',
      parameters: [name, email, PasswordHasher.hash(password)],
    );
    if (result.isEmpty) {
      return _json(409, {'message': 'Račun s ovom email adresom već postoji.'});
    }
    return _json(201, {'user': _user(result.first)});
  }

  Future<Response> _login(Request request) async {
    final body = await _requestBody(request);
    if (body == null) return _json(400, {'message': 'Neispravan zahtjev.'});

    final email = _stringValue(body['email'])?.trim().toLowerCase();
    final password = _stringValue(body['password']);
    if (email == null || !_isValidEmail(email) || password == null) {
      return _json(422, {
        'message': 'Unesite ispravnu email adresu i lozinku.',
      });
    }

    final result = await _database.execute(
      'SELECT user_id, name, email, password_hash FROM users '
      'WHERE LOWER(email) = \$1 AND is_active = TRUE LIMIT 1',
      parameters: [email],
    );
    if (result.isEmpty ||
        !PasswordHasher.verify(password, result.first[3]! as String)) {
      return _json(401, {'message': 'Email adresa ili lozinka nisu ispravni.'});
    }
    return _json(200, {'user': _user(result.first)});
  }

  Future<Response> _categories(Request request) async {
    final result = await _database.execute(
      'SELECT name FROM categories ORDER BY name',
    );
    return _json(200, {'categories': result.map((row) => row[0]).toList()});
  }

  Future<Response> _groups(Request request) async {
    final result = await _database.execute(
      'SELECT name FROM groups WHERE is_private = FALSE ORDER BY name',
    );
    return _json(200, {'groups': result.map((row) => row[0]).toList()});
  }

  Future<Response> _matchSummary(Request request) async {
    final result = await _database.execute(
      'SELECT COUNT(*)::int AS count, '
      'COALESCE((SELECT g.name FROM matches m '
      'JOIN item_reports r ON r.report_id = m.lost_report_id '
      'LEFT JOIN groups g ON g.group_id = r.group_id '
      'WHERE m.status = \'PENDING\' ORDER BY m.created_at DESC LIMIT 1), \'\') '
      'AS group_name FROM matches WHERE status = \'PENDING\'',
    );
    return _json(200, {'count': result.first[0], 'group': result.first[1]});
  }

  Future<Response> _reports(Request request) async {
    final query = request.url.queryParameters['query']?.trim();
    final status = request.url.queryParameters['status']?.toUpperCase();
    final category = request.url.queryParameters['category']?.trim();
    final rawDaysBack = request.url.queryParameters['days_back'];
    final daysBack = rawDaysBack == null ? null : int.tryParse(rawDaysBack);
    final group = request.url.queryParameters['group']?.trim();
    final rawRadiusKm = request.url.queryParameters['radius_km'];
    final radiusKm = rawRadiusKm == null ? null : double.tryParse(rawRadiusKm);
    final latitude = double.tryParse(
      request.url.queryParameters['latitude'] ?? '43.8563',
    );
    final longitude = double.tryParse(
      request.url.queryParameters['longitude'] ?? '18.4130',
    );
    if (status != null && !{'LOST', 'FOUND'}.contains(status)) {
      return _json(400, {'message': 'Nepoznata vrsta prijave.'});
    }
    if (rawDaysBack != null &&
        (daysBack == null || !{1, 7, 30}.contains(daysBack))) {
      return _json(400, {'message': 'Nepoznat vremenski period.'});
    }
    if (rawRadiusKm != null &&
        (radiusKm == null ||
            !radiusKm.isFinite ||
            radiusKm < 0.5 ||
            radiusKm > 50)) {
      return _json(400, {
        'message': 'Poluprečnik mora biti između 0.5 i 50 km.',
      });
    }
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return _json(400, {'message': 'Lokacija pretrage nije ispravna.'});
    }

    final result = await _database.execute(
      'SELECT r.report_id, r.title, r.description, r.type, r.created_at, '
      'r.location_name, c.name AS category, g.name AS group_name, '
      'u.name AS reporter_name, '
      '(SELECT p.photo_url FROM item_photos p '
      'WHERE p.report_id = r.report_id ORDER BY p.created_at LIMIT 1) AS photo_url '
      'FROM item_reports r '
      'JOIN categories c ON c.category_id = r.category_id '
      'JOIN users u ON u.user_id = r.user_id '
      'LEFT JOIN groups g ON g.group_id = r.group_id '
      'WHERE r.status = \'OPEN\' '
      'AND (\$1::text IS NULL OR r.title ILIKE \'%\' || \$1 || \'%\' '
      'OR COALESCE(r.description, \'\') ILIKE \'%\' || \$1 || \'%\' '
      'OR COALESCE(r.location_name, \'\') ILIKE \'%\' || \$1 || \'%\') '
      'AND (\$2::text IS NULL OR r.type = \$2) '
      'AND (\$3::text IS NULL OR c.name = \$3) '
      'AND (\$4::int IS NULL OR r.created_at >= NOW() - '
      '(\$4 * INTERVAL \'1 day\')) '
      'AND (\$5::text IS NULL OR g.name = \$5) '
      'AND (\$6::double precision IS NULL OR ('
      'r.location_lat IS NOT NULL AND r.location_lng IS NOT NULL AND '
      '6371 * 2 * ASIN(SQRT('
      'POWER(SIN(RADIANS(r.location_lat::double precision - '
      '\$7::double precision) / 2), 2) + '
      'COS(RADIANS(\$7::double precision)) * '
      'COS(RADIANS(r.location_lat::double precision)) * '
      'POWER(SIN(RADIANS(r.location_lng::double precision - '
      '\$8::double precision) / 2), 2)'
      ')) <= \$6)) '
      'ORDER BY r.created_at DESC LIMIT 100',
      parameters: [
        query == null || query.isEmpty ? null : query,
        status,
        category,
        daysBack,
        group == null || group.isEmpty ? null : group,
        radiusKm,
        latitude,
        longitude,
      ],
    );

    final reports = result.map((row) {
      final createdAt = row[4] as DateTime;
      return {
        'id': row[0].toString(),
        'title': row[1],
        'description': row[2],
        'type': row[3],
        'createdAt': createdAt.toIso8601String(),
        'location': row[5],
        'category': row[6],
        'group': row[7],
        'reporter': row[8],
        'photoUrl': row[9],
      };
    }).toList();
    return _json(200, {'reports': reports, 'count': reports.length});
  }

  Future<Map<String, dynamic>?> _requestBody(Request request) async {
    try {
      final decoded = jsonDecode(await request.readAsString());
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static Map<String, Object?> _user(ResultRow row) => {
    'id': row[0].toString(),
    'name': row[1],
    'email': row[2],
  };

  static String? _stringValue(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static bool _isValidEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  static Response _json(int statusCode, Object body) => Response(
    statusCode,
    body: jsonEncode(body),
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Middleware corsMiddleware() => (Handler innerHandler) {
  return (Request request) async {
    if (request.method == 'OPTIONS') {
      return Response(204, headers: _corsHeaders);
    }
    return (await innerHandler(request)).change(headers: _corsHeaders);
  };
};

const _corsHeaders = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, OPTIONS',
  'access-control-allow-headers': 'origin, content-type, accept',
};

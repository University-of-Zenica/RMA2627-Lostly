import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/config.dart';
import '../models/item_report.dart';
import '../models/lostly_user.dart';

class LostlyApiException implements Exception {
  const LostlyApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MatchSummary {
  const MatchSummary({required this.count, required this.group});

  final int count;
  final String group;
}

class LostlyApiService {
  static final shared = LostlyApiService();

  LostlyApiService({http.Client? client})
    : _client = client ?? http.Client(),
      _baseUri = Uri.parse(AppConfig.apiBaseUrl);

  final http.Client _client;
  final Uri _baseUri;

  Future<LostlyUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/auth/register',
      body: {'name': name, 'email': email, 'password': password},
    );
    return LostlyUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  Future<LostlyUser> login({
    required String email,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    return LostlyUser.fromJson(json['user'] as Map<String, dynamic>);
  }

  Future<List<String>> getCategories() async {
    final json = await _request('GET', '/categories');
    return (json['categories'] as List<dynamic>).cast<String>();
  }

  Future<List<String>> getGroups() async {
    final json = await _request('GET', '/groups');
    return (json['groups'] as List<dynamic>).cast<String>();
  }

  Future<List<ItemReport>> getReports({
    String? query,
    String? status,
    String? category,
    int? daysBack,
    String? group,
    double? radiusKm,
  }) async {
    final uri = _uri('/reports', {
      ...?query != null && query.trim().isNotEmpty
          ? {'query': query.trim()}
          : null,
      ...?status == null ? null : {'status': status},
      ...?category == null ? null : {'category': category},
      ...?daysBack == null ? null : {'days_back': '$daysBack'},
      ...?group == null ? null : {'group': group},
      ...?radiusKm == null
          ? null
          : {
              'radius_km': '$radiusKm',
              'latitude': '${AppConfig.searchLatitude}',
              'longitude': '${AppConfig.searchLongitude}',
            },
    });
    final json = await _requestUri('GET', uri);
    return (json['reports'] as List<dynamic>)
        .map((report) => ItemReport.fromJson(report as Map<String, dynamic>))
        .toList();
  }

  Future<MatchSummary> getMatchSummary() async {
    final json = await _request('GET', '/matches/summary');
    return MatchSummary(
      count: json['count'] as int,
      group: json['group'] as String,
    );
  }

  Uri _uri(String path, [Map<String, String> parameters = const {}]) =>
      _baseUri.replace(
        path: '${_baseUri.path}$path',
        queryParameters: parameters.isEmpty ? null : parameters,
      );

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) => _requestUri(method, _uri(path), body: body);

  Future<Map<String, dynamic>> _requestUri(
    String method,
    Uri uri, {
    Map<String, Object?>? body,
  }) async {
    try {
      final response =
          await (method == 'GET'
                  ? _client.get(uri)
                  : _client.post(
                      uri,
                      headers: {'content-type': 'application/json'},
                      body: jsonEncode(body),
                    ))
              .timeout(const Duration(seconds: 12));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const LostlyApiException('Server je vratio neispravan odgovor.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw LostlyApiException(
          decoded['message'] as String? ?? 'Zahtjev nije uspio.',
        );
      }
      return decoded;
    } on http.ClientException {
      throw const LostlyApiException(
        'Nije moguće povezati se sa serverom. Provjerite je li backend pokrenut.',
      );
    } on TimeoutException {
      throw const LostlyApiException(
        'Server trenutno ne odgovara. Pokušajte ponovo.',
      );
    } on FormatException {
      throw const LostlyApiException('Server je vratio neispravan odgovor.');
    }
  }
}

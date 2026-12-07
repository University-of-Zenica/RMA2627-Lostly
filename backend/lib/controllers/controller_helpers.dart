import 'dart:convert';

import 'package:shelf/shelf.dart';

Future<Map<String, dynamic>?> requestBody(Request request) async {
  try {
    final decoded = jsonDecode(await request.readAsString());
    return decoded is Map<String, dynamic> ? decoded : null;
  } on FormatException {
    return null;
  }
}

String? stringValue(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

bool isValidEmail(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

Response jsonResponse(int statusCode, Object body) => Response(
  statusCode,
  body: jsonEncode(body),
  headers: {'content-type': 'application/json; charset=utf-8'},
);

bool isUuid(String value) => RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
).hasMatch(value);

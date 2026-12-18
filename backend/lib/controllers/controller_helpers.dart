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

/// Whether [bytes] start like a JPEG, PNG, GIF, WebP or HEIC/HEIF image.
bool isImage(List<int> bytes) {
  if (bytes.length < 12) return false;
  bool at(int offset, String text) =>
      String.fromCharCodes(bytes.sublist(offset, offset + text.length)) == text;
  return (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) ||
      (bytes[0] == 0x89 && at(1, 'PNG')) ||
      at(0, 'GIF8') ||
      (at(0, 'RIFF') && at(8, 'WEBP')) ||
      at(4, 'ftyp');
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

bool isUuid(Object? value) => value is String && _uuid.hasMatch(value);

/// The signed-in user's id, set by the auth middleware.
String userIdOf(Request request) => request.context['userId']! as String;

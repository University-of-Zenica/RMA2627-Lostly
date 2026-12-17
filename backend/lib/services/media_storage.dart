import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/database_connection.dart';

class MediaStorageException implements Exception {
  const MediaStorageException(this.operation, [this.status]);

  final String operation;
  final int? status;

  @override
  String toString() => 'Supabase Storage $operation failed (status: $status)';
}

class MediaStorage {
  MediaStorage(this.projectUrl, this.bucket, this._key);

  factory MediaStorage.fromEnvironment() => MediaStorage(
    environmentValue('SUPABASE_URL', '').trim(),
    environmentValue('SUPABASE_MEDIA_BUCKET', '').trim(),
    environmentValue('SUPABASE_SECRET_KEY', '').trim(),
  );

  final String projectUrl;
  final String bucket;
  final String _key;

  Future<void> resolveReportPhotos(List<Map<String, Object?>> reports) async {
    final paths = reports
        .map((report) => report['photoUrl'])
        .whereType<String>()
        .where((value) => value.startsWith('items/'));
    Map<String, String> urls;
    try {
      urls = await signedUrls(paths);
    } on MediaStorageException catch (error) {
      developer.log(error.toString(), name: 'lostly.media');
      urls = {};
    } on FormatException {
      developer.log('Invalid Storage signing response', name: 'lostly.media');
      urls = {};
    }
    for (final report in reports) {
      final path = report['photoUrl'];
      if (path is String && path.startsWith('items/')) {
        report['photoUrl'] = urls[path];
      }
    }
  }

  Uri _uri(List<String> segments) {
    final project = Uri.tryParse(projectUrl);
    if (project == null ||
        project.scheme != 'https' ||
        project.host.isEmpty ||
        bucket.isEmpty ||
        _key.isEmpty) {
      throw const MediaStorageException('configuration');
    }
    return project.replace(
      pathSegments: ['storage', 'v1', 'object', ...segments],
    );
  }

  Future<void> upload(
    String path,
    Uint8List bytes, {
    required String contentType,
    bool upsert = false,
  }) async {
    await _send(
      'POST',
      [bucket, ...path.split('/')],
      body: bytes,
      contentType: contentType,
      upsert: upsert,
    );
  }

  Future<void> remove(List<String> paths) async {
    if (paths.isEmpty) return;
    await _send('DELETE', [bucket], body: jsonEncode({'prefixes': paths}));
  }

  Future<Uint8List?> readItemPhotoForMatching(String path) async {
    final segments = path.split('/');
    if (segments.length != 3 ||
        segments.first != 'items' ||
        !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(segments[1]) ||
        !RegExp(r'^[a-zA-Z0-9_-]+\.(?:png|jpe?g)$').hasMatch(segments[2])) {
      return null;
    }
    final client = http.Client();
    try {
      return await (() async {
        final request =
            http.Request('GET', _uri(['authenticated', bucket, ...segments]))
              ..followRedirects = false
              ..headers['apikey'] = _key;
        final response = await client.send(request);
        const limit = 262500;
        if (response.statusCode != 200 ||
            (response.contentLength ?? 0) > limit) {
          return null;
        }
        final bytes = BytesBuilder();
        await for (final chunk in response.stream) {
          if (bytes.length + chunk.length > limit) return null;
          bytes.add(chunk);
        }
        return bytes.takeBytes();
      })().timeout(const Duration(seconds: 5));
    } on MediaStorageException {
      return null;
    } on http.ClientException {
      return null;
    } on TimeoutException {
      return null;
    } finally {
      client.close();
    }
  }

  Future<Map<String, String>> signedUrls(Iterable<String> paths) async {
    final unique = paths.toSet();
    if (unique.isEmpty) return {};
    final response = await _send('POST', [
      'sign',
      bucket,
    ], body: jsonEncode({'paths': unique.toList(), 'expiresIn': 3600}));
    final entries = jsonDecode(response.body);
    if (entries is! List) {
      throw const FormatException('Expected an array of signed photo URLs');
    }
    return {
      for (final entry in entries.whereType<Map<String, dynamic>>())
        if (entry['path'] is String && entry['signedURL'] is String)
          entry['path'] as String: _uri([])
              .resolve('/storage/v1${entry['signedURL']}')
              .toString(),
    };
  }

  Future<http.Response> _send(
    String method,
    List<String> segments, {
    required Object body,
    String contentType = 'application/json',
    bool upsert = false,
  }) async {
    try {
      final request = http.Request(method, _uri(segments))
        ..headers.addAll({
          'apikey': _key,
          'content-type': contentType,
          if (upsert) 'x-upsert': 'true',
        });
      if (body is String) {
        request.body = body;
      } else {
        request.bodyBytes = body as Uint8List;
      }
      final response = await (() async {
        return http.Response.fromStream(await request.send());
      })().timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw MediaStorageException(method, response.statusCode);
      }
      return response;
    } on http.ClientException {
      throw MediaStorageException(method);
    } on TimeoutException {
      throw MediaStorageException(method);
    }
  }
}

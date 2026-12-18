import 'dart:io';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';

import '../config/database_connection.dart';

/// Largest accepted request body. Report photos are the biggest uploads
/// (checked again, more strictly, by their controllers).
const maxRequestBytes = 5 * 1024 * 1024;

/// Caps request bodies, limits how often the sign-in endpoints can be called,
/// and adds headers that stop browsers from sniffing or caching responses.
Middleware securityMiddleware({RateLimiter? limiter}) {
  final rateLimiter = limiter ?? RateLimiter();
  return (handler) => (request) async {
    final declared = request.contentLength;
    if (declared != null && declared > maxRequestBytes) return _tooLarge();
    final body = await _readLimited(request);
    if (body == null) return _tooLarge();
    if (!rateLimiter.allow(request)) {
      return _json(
        429,
        'Previše pokušaja. Pokušajte ponovo za nekoliko minuta.',
      );
    }
    final response = await handler(request.change(body: body));
    return response.change(
      headers: {
        'x-content-type-options': 'nosniff',
        'cache-control': 'no-store',
        ...response.headers,
      },
    );
  };
}

/// Counts requests to the sign-in endpoints per client in a sliding window.
class RateLimiter {
  RateLimiter({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const _window = Duration(minutes: 15);
  static const _limits = {
    'api/auth/login': 10,
    'api/auth/register': 10,
    'api/auth/forgot-password': 5,
    'api/auth/reset-password': 10,
  };

  final DateTime Function() _clock;
  final _hits = <String, List<DateTime>>{};

  bool allow(Request request) {
    final limit = _limits[request.url.path];
    if (limit == null || request.method != 'POST') return true;
    final now = _clock();
    if (_hits.length > 10000) {
      _hits.removeWhere((_, times) => now.difference(times.last) > _window);
    }
    final times = _hits.putIfAbsent(
      '${request.url.path} ${_clientAddress(request)}',
      () => [],
    )..removeWhere((time) => now.difference(time) > _window);
    if (times.length >= limit) return false;
    times.add(now);
    return true;
  }
}

String _clientAddress(Request request) {
  // On Vercel the platform sets x-forwarded-for; elsewhere it can be forged.
  if (isVercelWorker) {
    final forwarded = request.headers['x-forwarded-for']?.split(',').first;
    if (forwarded != null && forwarded.trim().isNotEmpty) {
      return forwarded.trim();
    }
  }
  final info = request.context['shelf.io.connection_info'];
  return info is HttpConnectionInfo ? info.remoteAddress.address : 'unknown';
}

Future<Uint8List?> _readLimited(Request request) async {
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in request.read()) {
    if (bytes.length + chunk.length > maxRequestBytes) return null;
    bytes.add(chunk);
  }
  return bytes.takeBytes();
}

Response _tooLarge() => _json(413, 'Zahtjev je prevelik.');

Response _json(int status, String message) => Response(
  status,
  body: '{"message":"$message"}',
  headers: {'content-type': 'application/json; charset=utf-8'},
);

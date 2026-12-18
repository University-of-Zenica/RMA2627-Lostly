import 'dart:convert';
import 'dart:io';

import 'package:dotenv/dotenv.dart';
import 'package:postgres/postgres.dart';

final isVercelWorker = Platform.environment['LOSTLY_VERCEL_WORKER'] == '1';
final environment = DotEnv(includePlatformEnvironment: true, quiet: true)
  ..load(isVercelWorker ? const [] : const ['.env']);

bool get _isSupabaseDatabase {
  final host = _env('DB_HOST', '').toLowerCase();
  return host.endsWith('.supabase.co') || host.endsWith('.pooler.supabase.com');
}

Future<Connection> openDatabase() => Connection.open(
  Endpoint(
    host: _env('DB_HOST', 'localhost'),
    port: int.parse(_env('DB_PORT', '5432')),
    database: _env('DB_NAME', 'lostly'),
    username: _env('DB_USER', 'lostly_app'),
    password: _env('DB_PASSWORD', ''),
  ),
  settings: ConnectionSettings(
    sslMode: SslMode.values.byName(
      _env(
        'DB_SSL_MODE',
        isVercelWorker || _isSupabaseDatabase ? 'verifyFull' : 'disable',
      ),
    ),
    securityContext: _databaseSecurityContext(),
  ),
);

SecurityContext? _databaseSecurityContext() {
  final certificate = _env(
    'DB_SSL_ROOT_CERT',
    '',
  ).replaceAll(r'\n', '\n').trim();
  if (certificate.isNotEmpty) {
    return SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(utf8.encode(certificate));
  }
  if (!_isSupabaseDatabase) return null;
  final ca = File(
    isVercelWorker ? 'supabase-ca.crt' : 'vercel/supabase-ca.crt',
  );
  return SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(ca.readAsBytesSync());
}

String environmentValue(String name, String fallback) => _env(name, fallback);

String _env(String name, String fallback) => environment[name] ?? fallback;

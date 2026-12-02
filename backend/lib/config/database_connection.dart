import 'package:dotenv/dotenv.dart';
import 'package:postgres/postgres.dart';

final environment = DotEnv(includePlatformEnvironment: true)..load();

Future<Connection> openDatabase() => Connection.open(
  Endpoint(
    host: _env('DB_HOST', 'localhost'),
    port: int.parse(_env('DB_PORT', '5432')),
    database: _env('DB_NAME', 'lostly'),
    username: _env('DB_USER', 'lostly_app'),
    password: _env('DB_PASSWORD', ''),
  ),
  settings: const ConnectionSettings(sslMode: SslMode.disable),
);

String environmentValue(String name, String fallback) => _env(name, fallback);

String _env(String name, String fallback) => environment[name] ?? fallback;

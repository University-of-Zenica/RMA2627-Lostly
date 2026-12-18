import 'dart:io';

import 'package:postgres/postgres.dart';

import 'package:lostly_api/backend.dart';

import 'create_admin.dart' show ensureSingleAdmin;
import 'seed_demo_photos.dart' show seedDemoPhotos;

Future<void> main(List<String> arguments) async {
  final migrationsOnly = arguments.contains('--migrations-only');
  final database = await openDatabase();
  try {
    await database.execute(
      'CREATE TABLE IF NOT EXISTS schema_migrations ('
      'name VARCHAR(255) PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW())',
    );

    for (final migration in _sqlFilesIn('../database/migrations')) {
      final name = migration.uri.pathSegments.last;
      final applied = await database.execute(
        'SELECT 1 FROM schema_migrations WHERE name = \$1',
        parameters: [name],
      );
      if (applied.isNotEmpty) continue;

      final sql = await migration.readAsString();
      if (await _migrationObjectsExist(database, sql)) {
        await _recordMigration(database, name);
        stdout.writeln('Detected existing schema for $name');
        continue;
      }

      await database.runTx((transaction) async {
        await transaction.execute(sql, queryMode: QueryMode.simple);
        await _recordMigration(transaction, name);
      });
      stdout.writeln('Applied $name');
    }

    if (await ensureSingleAdmin(database)) {
      stdout.writeln('Administrator account is ready');
    }

    if (migrationsOnly) return;
    for (final seed in _sqlFilesIn('../database/seeds')) {
      await database.execute(
        await seed.readAsString(),
        queryMode: QueryMode.simple,
      );
      stdout.writeln('Applied seed ${seed.uri.pathSegments.last}');
    }
    if (environmentValue('SUPABASE_MEDIA_BUCKET', '').isNotEmpty) {
      await seedDemoPhotos(database);
    }
  } finally {
    await database.close();
  }
}

List<File> _sqlFilesIn(String directory) =>
    Directory(directory)
        .listSync()
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.sql'))
        .toList()
      ..sort((left, right) => left.path.compareTo(right.path));

Future<bool> _migrationObjectsExist(Session database, String sql) async {
  final tables = RegExp(
    r'CREATE TABLE\s+(?:IF NOT EXISTS\s+)?([a-z_][a-z0-9_]*)',
    caseSensitive: false,
  ).allMatches(sql).map((match) => match[1]!.toLowerCase()).toSet();

  if (tables.isNotEmpty) {
    var existingCount = 0;
    for (final table in tables) {
      final result = await database.execute(
        'SELECT 1 FROM information_schema.tables '
        'WHERE table_schema = current_schema() AND table_name = \$1',
        parameters: [table],
      );
      if (result.isNotEmpty) existingCount++;
    }
    if (existingCount > 0 && existingCount < tables.length) {
      throw StateError(
        'Migration contains a partial existing schema. Resolve it before continuing.',
      );
    }
    return existingCount == tables.length;
  }

  final alteredTable = RegExp(
    r'ALTER TABLE\s+([a-z_][a-z0-9_]*)\s+ADD COLUMN\s+([a-z_][a-z0-9_]*)',
    caseSensitive: false,
  ).firstMatch(sql);
  if (alteredTable != null) {
    final result = await database.execute(
      'SELECT 1 FROM information_schema.columns '
      'WHERE table_schema = current_schema() '
      'AND table_name = \$1 AND column_name = \$2',
      parameters: [
        alteredTable[1]!.toLowerCase(),
        alteredTable[2]!.toLowerCase(),
      ],
    );
    return result.isNotEmpty;
  }

  // A migration that only replaces views can always be applied again.
  if (RegExp(r'CREATE OR REPLACE VIEW', caseSensitive: false).hasMatch(sql)) {
    return false;
  }
  throw StateError('Could not inspect migration schema objects.');
}

Future<void> _recordMigration(Session database, String name) async {
  await database.execute(
    'INSERT INTO schema_migrations (name) VALUES (\$1) '
    'ON CONFLICT (name) DO NOTHING',
    parameters: [name],
  );
}

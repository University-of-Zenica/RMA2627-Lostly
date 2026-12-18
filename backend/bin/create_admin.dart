import 'dart:io';

import 'package:postgres/postgres.dart';

import 'package:lostly_api/backend.dart';
import 'package:lostly_api/services/password_hasher.dart';

/// Creates (or refreshes) the single Lostly administrator account from
/// ADMIN_EMAIL, ADMIN_PASSWORD and optional ADMIN_NAME in `.env`.
Future<void> main() async {
  final database = await openDatabase();
  try {
    if (!await ensureSingleAdmin(database)) {
      stderr.writeln('Set ADMIN_EMAIL and ADMIN_PASSWORD in backend/.env.');
      exitCode = 64;
      return;
    }
    stdout.writeln('Administrator account is ready.');
  } finally {
    await database.close();
  }
}

/// Makes the configured account the only administrator. Every other account
/// loses the admin role, and a unique index stops a second admin from being
/// added later. Returns false when the credentials are not configured.
Future<bool> ensureSingleAdmin(SessionExecutor database) async {
  final email = environmentValue('ADMIN_EMAIL', '').trim();
  final password = environmentValue('ADMIN_PASSWORD', '');
  final name = environmentValue('ADMIN_NAME', 'Lostly Admin').trim();
  if (!email.contains('@') || password.length < 8) return false;

  final passwordHash = PasswordHasher.hash(password);
  await database.runTx((tx) async {
    await tx.execute(
      "UPDATE users SET role = 'user' "
      "WHERE role = 'admin' AND lower(email) <> lower(\$1)",
      parameters: [email],
    );
    await tx.execute(
      'INSERT INTO users (name, email, password_hash, role, email_verified, '
      'is_active, suspended) '
      "VALUES (\$1, \$2, \$3, 'admin', TRUE, TRUE, FALSE) "
      'ON CONFLICT ((lower(email))) DO UPDATE SET '
      "password_hash = EXCLUDED.password_hash, role = 'admin', "
      'email_verified = TRUE, is_active = TRUE, suspended = FALSE',
      parameters: [name.isEmpty ? 'Lostly Admin' : name, email, passwordHash],
    );
    await tx.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS users_single_admin_idx '
      "ON users (role) WHERE role = 'admin'",
    );
  });
  return true;
}

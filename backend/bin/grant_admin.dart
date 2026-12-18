import 'dart:io';

import 'package:lostly_api/backend.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1 || !arguments.single.contains('@')) {
    stderr.writeln('Usage: dart run bin/grant_admin.dart <account-email>');
    exitCode = 64;
    return;
  }

  final database = await openDatabase();
  try {
    final rows = await database.execute(
      "UPDATE users SET role = 'admin' WHERE lower(email) = lower(\$1) "
      'AND is_active AND NOT suspended RETURNING user_id',
      parameters: [arguments.single.trim()],
    );
    if (rows.isEmpty) {
      stderr.writeln('No active, unsuspended account found for that email.');
      exitCode = 1;
      return;
    }
    stdout.writeln('Administrator access granted. Sign out and sign in again.');
  } finally {
    await database.close();
  }
}

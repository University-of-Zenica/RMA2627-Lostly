import 'dart:convert';
import 'dart:io';

import 'package:lostly_api/backend.dart';
import 'package:lostly_api/repositories/report_repository.dart';
import 'package:lostly_api/services/media_storage.dart';
import 'package:lostly_api/services/report_match_scoring.dart';
import 'package:postgres/postgres.dart';

Future<void> main(List<String> arguments) async {
  final apply = arguments.contains('--apply');
  final fingerprintPhotos = arguments.contains('--fingerprint-photos');
  if (arguments.any(
        (argument) =>
            !const {'--apply', '--fingerprint-photos'}.contains(argument),
      ) ||
      (fingerprintPhotos && !apply)) {
    stderr.writeln(
      'Usage: dart run bin/backfill_report_matches.dart [--apply [--fingerprint-photos]]',
    );
    exitCode = 64;
    return;
  }

  final database = await openDatabase();
  final storage = MediaStorage.fromEnvironment();
  try {
    if (fingerprintPhotos) {
      final (updated, skipped) = await _fingerprintPhotos(database, storage);
      stdout.writeln(
        'Fingerprinted $updated photo(s) and skipped $skipped unreadable or unsupported photo(s).',
      );
    }
    final matches = await ReportRepository(
      database,
      storage,
    ).backfillMatches(apply: apply);
    stdout.writeln(
      apply
          ? 'Added $matches match(es).'
          : 'Dry run would add $matches match(es).',
    );
  } finally {
    await database.close();
  }
}

Future<(int, int)> _fingerprintPhotos(
  Connection database,
  MediaStorage storage,
) async {
  String? after;
  var updated = 0;
  var skipped = 0;
  final inlinePrefix = RegExp(r'^data:image/(?:png|jpeg);base64,');
  while (true) {
    final photos = await database.execute(
      '''SELECT p.photo_id, p.photo_url FROM item_photos p
        JOIN item_reports r USING (report_id)
        JOIN users owner USING (user_id)
        LEFT JOIN groups visibility USING (group_id)
        WHERE p.match_fingerprint IS NULL AND r.status = 'OPEN'
          AND owner.is_active AND NOT COALESCE(visibility.is_private, FALSE)
          AND (\$1::uuid IS NULL OR p.photo_id > \$1)
          AND (p.photo_url LIKE 'items/%' OR (
            p.photo_url ~ '^data:image/(png|jpeg);base64,' AND length(p.photo_url) <= 350023
          ))
        ORDER BY p.photo_id LIMIT 25''',
      parameters: [after],
    );
    if (photos.isEmpty) break;
    for (final photo in photos) {
      final id = photo[0].toString();
      final url = photo[1] as String;
      after = id;
      String? fingerprint;
      try {
        final prefix = inlinePrefix.firstMatch(url);
        final bytes = prefix != null
            ? base64Decode(url.substring(prefix.end))
            : await storage.readItemPhotoForMatching(url);
        if (bytes != null) fingerprint = photoMatchFingerprint(bytes);
      } on FormatException {
        // An invalid inline photo carries no matching evidence.
      }
      if (fingerprint == null) {
        skipped++;
        continue;
      }
      final result = await database.execute(
        '''UPDATE item_photos SET match_fingerprint = \$1
          WHERE photo_id = \$2 AND photo_url = \$3 AND match_fingerprint IS NULL''',
        parameters: [fingerprint, id, url],
      );
      updated += result.affectedRows;
    }
  }
  return (updated, skipped);
}

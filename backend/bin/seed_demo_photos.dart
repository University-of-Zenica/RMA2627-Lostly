import 'dart:io';

import 'package:lostly_api/backend.dart';
import 'package:lostly_api/services/media_storage.dart';
import 'package:lostly_api/services/report_match_scoring.dart';
import 'package:postgres/postgres.dart';

Future<void> main() async {
  final db = await openDatabase();
  try {
    await seedDemoPhotos(db);
  } finally {
    await db.close();
  }
}

Future<void> seedDemoPhotos(Connection db) async {
  final storage = MediaStorage.fromEnvironment();
  const files = {
    '401': '401',
    '402': '402',
    '403': '403',
    '404': '404',
    '405': '405',
    '406': '406',
    '407': '407',
    '408': '408',
    '4a70': '401',
    '2ad9': '2ad9',
    '413': '413',
    '414': '414',
    '415': '415',
    '416': '416',
    '417': '413',
  };
  var added = 0;
  for (final entry in files.entries) {
    final id = '00000000-0000-4000-8000-${entry.key.padLeft(12, '0')}';
    final path = 'items/demo/${entry.value}.jpg';
    final inserted = await db.runTx((tx) async {
      final report = await tx.execute(
        'SELECT report_id FROM item_reports WHERE report_id = \$1 FOR UPDATE',
        parameters: [id],
      );
      if (report.isEmpty) return false;
      final existing = await tx.execute(
        'SELECT 1 FROM item_photos WHERE report_id = \$1 LIMIT 1',
        parameters: [id],
      );
      if (existing.isNotEmpty) return false;
      final bytes = await File('../database/demo_photos/${entry.value}.jpg')
          .readAsBytes();
      await storage.upload(
        path,
        bytes,
        contentType: 'image/jpeg',
        upsert: true,
      );
      await tx.execute(
        'INSERT INTO item_photos (report_id, photo_url, position, match_fingerprint) '
        'VALUES (\$1, \$2, 0, \$3)',
        parameters: [id, path, photoMatchFingerprint(bytes)],
      );
      return true;
    });
    if (inserted) added++;
  }
  stdout.writeln('Attached demo photos to $added reports.');
}

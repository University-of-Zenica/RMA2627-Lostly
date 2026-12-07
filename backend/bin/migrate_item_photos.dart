import 'dart:async';
import 'dart:io';

import 'package:lostly_api/backend.dart';
import 'package:lostly_api/services/media_storage.dart';

Future<void> main() async {
  final database = await openDatabase();
  final storage = MediaStorage.fromEnvironment();
  var migrated = 0;
  try {
    while (true) {
      final rows = await database.execute(
        "SELECT photo_id, report_id, photo_url FROM item_photos "
        "WHERE photo_url LIKE 'data:image/png;base64,%' "
        "ORDER BY photo_id LIMIT 25",
      );
      if (rows.isEmpty) break;
      for (final row in rows) {
        final photoId = row[0];
        final reportId = row[1];
        final original = row[2] as String;
        final path = 'items/$reportId/$photoId.png';
        await storage.upload(
          path,
          UriData.parse(original).contentAsBytes(),
          contentType: 'image/png',
          upsert: true,
        );
        final result = await database.execute(
          'UPDATE item_photos SET photo_url = \$1 '
          'WHERE photo_id = \$2 AND photo_url = \$3 RETURNING photo_id',
          parameters: [path, photoId, original],
        );
        migrated += result.length;
      }
    }
    stdout.writeln('Migrated $migrated item photo(s).');
  } finally {
    await database.close();
  }
}

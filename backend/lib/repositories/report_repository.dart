import 'package:postgres/postgres.dart';

class ReportRepository {
  ReportRepository(this._database);

  final Connection _database;

  Future<List<Map<String, Object?>>> searchReports({
    required String? query,
    required String? status,
    required String? category,
    required int? daysBack,
    required String? group,
    required double? radiusKm,
    required double latitude,
    required double longitude,
  }) async {
    final result = await _database.execute(
      'SELECT r.report_id, r.title, r.description, r.type, r.created_at, '
      'r.location_name, c.name AS category, g.name AS group_name, '
      'u.name AS reporter_name, '
      '(SELECT p.photo_url FROM item_photos p '
      'WHERE p.report_id = r.report_id ORDER BY p.created_at LIMIT 1) AS photo_url '
      'FROM item_reports r '
      'JOIN categories c ON c.category_id = r.category_id '
      'JOIN users u ON u.user_id = r.user_id '
      'LEFT JOIN groups g ON g.group_id = r.group_id '
      'WHERE r.status = \'OPEN\' '
      'AND (\$1::text IS NULL OR r.title ILIKE \'%\' || \$1 || \'%\' '
      'OR COALESCE(r.description, \'\') ILIKE \'%\' || \$1 || \'%\' '
      'OR COALESCE(r.location_name, \'\') ILIKE \'%\' || \$1 || \'%\') '
      'AND (\$2::text IS NULL OR r.type = \$2) '
      'AND (\$3::text IS NULL OR c.name = \$3) '
      'AND (\$4::int IS NULL OR r.created_at >= NOW() - '
      '(\$4 * INTERVAL \'1 day\')) '
      'AND (\$5::text IS NULL OR g.name = \$5) '
      'AND (\$6::double precision IS NULL OR ('
      'r.location_lat IS NOT NULL AND r.location_lng IS NOT NULL AND '
      '6371 * 2 * ASIN(SQRT('
      'POWER(SIN(RADIANS(r.location_lat::double precision - '
      '\$7::double precision) / 2), 2) + '
      'COS(RADIANS(\$7::double precision)) * '
      'COS(RADIANS(r.location_lat::double precision)) * '
      'POWER(SIN(RADIANS(r.location_lng::double precision - '
      '\$8::double precision) / 2), 2)'
      ')) <= \$6)) '
      'ORDER BY r.created_at DESC LIMIT 100',
      parameters: [
        query,
        status,
        category,
        daysBack,
        group,
        radiusKm,
        latitude,
        longitude,
      ],
    );

    return result.map((row) {
      final createdAt = row[4]! as DateTime;
      return {
        'id': row[0].toString(),
        'title': row[1],
        'description': row[2],
        'type': row[3],
        'createdAt': createdAt.toIso8601String(),
        'location': row[5],
        'category': row[6],
        'group': row[7],
        'reporter': row[8],
        'photoUrl': row[9],
      };
    }).toList();
  }
}

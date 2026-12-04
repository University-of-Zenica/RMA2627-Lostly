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

  Future<List<Map<String, Object?>>> userReports(String userId) async {
    final result = await _database.execute(
      'SELECT r.report_id, r.title, r.description, r.type, r.created_at, '
      'r.location_name, c.name AS category, g.name AS group_name, '
      'u.name AS reporter_name, '
      '(SELECT p.photo_url FROM item_photos p '
      'WHERE p.report_id = r.report_id ORDER BY p.created_at LIMIT 1) AS photo_url, '
      'r.status, r.closed_reason '
      'FROM item_reports r '
      'JOIN categories c ON c.category_id = r.category_id '
      'JOIN users u ON u.user_id = r.user_id '
      'LEFT JOIN groups g ON g.group_id = r.group_id '
      'WHERE r.user_id = \$1 ORDER BY r.created_at DESC',
      parameters: [userId],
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
        'status': row[10],
        'closedReason': row[11],
      };
    }).toList();
  }

  Future<List<Map<String, Object?>>> reportMatches({
    required String reportId,
    required String userId,
  }) async {
    final result = await _database.execute(
      'SELECT m.match_id, m.similarity_score::double precision, candidate.title, '
      'candidate.location_name, candidate_user.name, m.status, '
      'pickup.status, requester.name '
      'FROM matches m '
      'JOIN item_reports owned ON owned.report_id IN '
      '(m.lost_report_id, m.found_report_id) '
      'JOIN item_reports candidate ON candidate.report_id = CASE '
      'WHEN owned.report_id = m.lost_report_id THEN m.found_report_id '
      'ELSE m.lost_report_id END '
      'JOIN users candidate_user ON candidate_user.user_id = candidate.user_id '
      'LEFT JOIN pickup_requests pickup ON pickup.match_id = m.match_id '
      'LEFT JOIN users requester ON requester.user_id = pickup.user_id '
      'WHERE owned.report_id = \$1 AND owned.user_id = \$2 '
      'ORDER BY m.similarity_score DESC NULLS LAST, m.created_at DESC',
      parameters: [reportId, userId],
    );
    return result.map((row) {
      final score = row[1] as num?;
      return {
        'id': row[0].toString(),
        'score': score?.toDouble(),
        'title': row[2],
        'location': row[3],
        'reporter': row[4],
        'status': row[5],
        'requestStatus': row[6],
        'requester': row[7],
      };
    }).toList();
  }

  Future<bool> closeReport({
    required String reportId,
    required String userId,
    required String reason,
  }) async {
    final result = await _database.execute(
      'UPDATE item_reports SET status = \'CLOSED\', closed_reason = \$3 '
      'WHERE report_id = \$1 AND user_id = \$2 AND status = \'OPEN\' '
      'RETURNING report_id',
      parameters: [reportId, userId, reason],
    );
    return result.isNotEmpty;
  }

  Future<bool> updateReport({
    required String reportId,
    required String userId,
    required String title,
    required String? description,
    required String? location,
  }) async {
    final result = await _database.execute(
      'UPDATE item_reports SET title = \$3, description = \$4, '
      'location_name = \$5 WHERE report_id = \$1 AND user_id = \$2 '
      'AND status = \'OPEN\' RETURNING report_id',
      parameters: [reportId, userId, title, description, location],
    );
    return result.isNotEmpty;
  }

  Future<bool> flagPotentialTheft({
    required String reportId,
    required String userId,
  }) async {
    final result = await _database.execute(
      'INSERT INTO incidents (user_id, report_id, title, type, description) '
      'SELECT \$2, r.report_id, r.title, \'POTENTIAL_THEFT\', '
      '\'Prijava je označena kao potencijalno ukradena.\' '
      'FROM item_reports r WHERE r.report_id = \$1 AND r.user_id = \$2 '
      'AND r.status = \'OPEN\' AND NOT EXISTS ('
      'SELECT 1 FROM incidents i WHERE i.report_id = r.report_id '
      'AND i.user_id = \$2 AND i.type = \'POTENTIAL_THEFT\' AND i.status = \'OPEN\') '
      'RETURNING incident_id',
      parameters: [reportId, userId],
    );
    return result.isNotEmpty;
  }

  Future<Map<String, int>> userSummary(String userId) async {
    final result = await _database.execute(
      'SELECT '
      '(SELECT COUNT(*) FROM group_members WHERE user_id = \$1) AS communities, '
      '(SELECT COUNT(*) FROM incidents WHERE user_id = \$1 AND status = \'OPEN\') '
      'AS incidents, '
      '(SELECT COUNT(*) FROM item_reports WHERE user_id = \$1 '
      'AND status = \'CLOSED\' AND closed_reason = \'RETURNED_THROUGH_LOSTLY\') '
      'AS returned',
      parameters: [userId],
    );
    final row = result.first;
    return {
      'communities': row[0]! as int,
      'incidents': row[1]! as int,
      'returned': row[2]! as int,
    };
  }
}

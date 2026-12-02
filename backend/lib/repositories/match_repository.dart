import 'package:postgres/postgres.dart';

class MatchRepository {
  MatchRepository(this._database);

  final Connection _database;

  Future<Map<String, Object?>> getPendingSummary() async {
    final result = await _database.execute(
      'SELECT COUNT(*)::int AS count, '
      'COALESCE((SELECT g.name FROM matches m '
      'JOIN item_reports r ON r.report_id = m.lost_report_id '
      'LEFT JOIN groups g ON g.group_id = r.group_id '
      'WHERE m.status = \'PENDING\' ORDER BY m.created_at DESC LIMIT 1), \'\') '
      'AS group_name FROM matches WHERE status = \'PENDING\'',
    );
    return {'count': result.first[0], 'group': result.first[1]};
  }
}

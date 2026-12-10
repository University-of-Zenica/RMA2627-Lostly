import 'package:postgres/postgres.dart';

class CatalogRepository {
  CatalogRepository(this._database);

  final Connection _database;

  Future<List<Object?>> getCategories() async {
    final result = await _database.execute(
      'SELECT name FROM categories ORDER BY name',
    );
    return result.map((row) => row[0]).toList();
  }

  /// Događaji koji trenutno traju i imaju zonu na mapi.
  Future<List<Map<String, Object?>>> getActiveEvents(String userId) async {
    final result = await _database.execute(
      '''SELECT e.event_id, e.name, e.location_lat::float8,
        e.location_lng::float8, e.zone_radius_m
      FROM events e
      JOIN groups g ON g.group_id = e.group_id
      WHERE e.location_lat IS NOT NULL AND e.location_lng IS NOT NULL
        AND e.zone_radius_m IS NOT NULL
        AND e.start_date <= NOW()
        AND (e.end_date IS NULL OR e.end_date >= NOW())
        AND (NOT g.is_private OR EXISTS (
          SELECT 1 FROM group_members m
          WHERE m.group_id = g.group_id AND m.user_id = \$1::uuid
        ))
      ORDER BY e.start_date DESC''',
      parameters: [userId],
    );
    return [
      for (final row in result)
        {
          'id': row[0].toString(),
          'name': row[1],
          'latitude': row[2],
          'longitude': row[3],
          'radius': row[4],
        },
    ];
  }

  Future<List<Object?>> getPublicGroups() async {
    final result = await _database.execute(
      'SELECT name FROM groups WHERE is_private = FALSE ORDER BY name',
    );
    return result.map((row) => row[0]).toList();
  }
}

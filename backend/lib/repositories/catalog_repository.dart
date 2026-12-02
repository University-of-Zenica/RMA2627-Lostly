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

  Future<List<Object?>> getPublicGroups() async {
    final result = await _database.execute(
      'SELECT name FROM groups WHERE is_private = FALSE ORDER BY name',
    );
    return result.map((row) => row[0]).toList();
  }
}

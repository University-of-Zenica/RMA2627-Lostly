import 'package:postgres/postgres.dart';

import '../models/user.dart';

class AuthRepository {
  AuthRepository(this._database);

  final Connection _database;

  Future<User?> createUser({
    required String name,
    required String email,
    required String passwordHash,
  }) async {
    final result = await _database.execute(
      'INSERT INTO users (name, email, password_hash) '
      'VALUES (\$1, \$2, \$3) ON CONFLICT DO NOTHING '
      'RETURNING user_id, name, email, phone, city, created_at',
      parameters: [name, email, passwordHash],
    );
    return result.isEmpty ? null : User.fromRow(result.first);
  }

  Future<User?> updateProfile({
    required String userId,
    required String name,
    required String? phone,
    required String? city,
  }) async {
    final result = await _database.execute(
      'UPDATE users SET name = \$2, phone = \$3, city = \$4 '
      'WHERE user_id = \$1 '
      'RETURNING user_id, name, email, phone, city, created_at',
      parameters: [userId, name, phone, city],
    );
    return result.isEmpty ? null : User.fromRow(result.first);
  }

  Future<bool> updatePassword(String userId, String passwordHash) async {
    final result = await _database.execute(
      'UPDATE users SET password_hash = \$2 WHERE user_id = \$1 '
      'AND is_active = TRUE RETURNING user_id',
      parameters: [userId, passwordHash],
    );
    return result.isNotEmpty;
  }

  Future<UserCredentials?> findActiveUserByEmail(String email) async {
    final result = await _database.execute(
      'SELECT user_id, name, email, phone, city, created_at, password_hash '
      'FROM users '
      'WHERE LOWER(email) = \$1 AND is_active = TRUE LIMIT 1',
      parameters: [email],
    );
    if (result.isEmpty) return null;

    return UserCredentials(
      user: User.fromRow(result.first),
      passwordHash: result.first[6]! as String,
    );
  }

  Future<UserCredentials?> findActiveUserById(String userId) async {
    final result = await _database.execute(
      'SELECT user_id, name, email, phone, city, created_at, password_hash '
      'FROM users WHERE user_id = \$1 AND is_active = TRUE LIMIT 1',
      parameters: [userId],
    );
    if (result.isEmpty) return null;

    return UserCredentials(
      user: User.fromRow(result.first),
      passwordHash: result.first[6]! as String,
    );
  }
}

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
      'RETURNING user_id, name, email, created_at',
      parameters: [name, email, passwordHash],
    );
    return result.isEmpty ? null : User.fromRow(result.first);
  }

  Future<User?> updateUserName(String userId, String name) async {
    final result = await _database.execute(
      'UPDATE users SET name = \$2 WHERE user_id = \$1 '
      'RETURNING user_id, name, email, created_at',
      parameters: [userId, name],
    );
    return result.isEmpty ? null : User.fromRow(result.first);
  }

  Future<UserCredentials?> findActiveUserByEmail(String email) async {
    final result = await _database.execute(
      'SELECT user_id, name, email, password_hash, created_at FROM users '
      'WHERE LOWER(email) = \$1 AND is_active = TRUE LIMIT 1',
      parameters: [email],
    );
    if (result.isEmpty) return null;

    return UserCredentials(
      user: User.fromRow(result.first, createdAtIndex: 4),
      passwordHash: result.first[3]! as String,
    );
  }
}

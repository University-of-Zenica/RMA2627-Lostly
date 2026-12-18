import 'package:postgres/postgres.dart';

import '../models/user.dart';
import '../services/password_hasher.dart';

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
      'RETURNING user_id, name, email, phone, city, created_at, avatar_url, email_verified, role',
      parameters: [name, email, passwordHash],
    );
    return result.isEmpty ? null : User.fromRow(result.first);
  }

  Future<User?> updateProfile({
    required String userId,
    required String name,
    required String? phone,
    required String? city,
    String? avatar,
  }) async {
    final result = await _database.execute(
      'UPDATE users SET name = \$2, phone = \$3, city = \$4, '
      'avatar_url = COALESCE(\$5, avatar_url) '
      'WHERE user_id = \$1 AND is_active '
      'RETURNING user_id, name, email, phone, city, created_at, avatar_url, email_verified, role',
      parameters: [userId, name, phone, city, avatar],
    );
    return result.isEmpty ? null : User.fromRow(result.first);
  }

  Future<bool> updatePassword(String userId, String passwordHash) async {
    final result = await _database.execute(
      'UPDATE users SET password_hash = \$2 WHERE user_id = \$1 '
      'AND is_active = TRUE AND NOT suspended RETURNING user_id',
      parameters: [userId, passwordHash],
    );
    return result.isNotEmpty;
  }

  Future<UserCredentials?> findActiveUserByEmail(String email) async {
    final result = await _database.execute(
      'SELECT user_id, name, email, phone, city, created_at, avatar_url, email_verified, role, password_hash '
      'FROM users '
      'WHERE LOWER(email) = \$1 AND is_active = TRUE AND NOT suspended LIMIT 1',
      parameters: [email],
    );
    if (result.isEmpty) return null;

    return UserCredentials(
      user: User.fromRow(result.first),
      passwordHash: result.first[9]! as String,
    );
  }

  Future<UserCredentials?> findActiveUserById(String userId) async {
    final result = await _database.execute(
      'SELECT user_id, name, email, phone, city, created_at, avatar_url, email_verified, role, password_hash '
      'FROM users WHERE user_id = \$1 AND is_active = TRUE AND NOT suspended LIMIT 1',
      parameters: [userId],
    );
    if (result.isEmpty) return null;

    return UserCredentials(
      user: User.fromRow(result.first),
      passwordHash: result.first[9]! as String,
    );
  }

  /// Whether the account is usable and still has the password whose
  /// [fingerprint] the token carries.
  Future<bool> isActive(String userId, String fingerprint) async {
    final rows = await _database.execute(
      'SELECT password_hash FROM users '
      'WHERE user_id = \$1 AND is_active AND NOT suspended',
      parameters: [userId],
    );
    return rows.isNotEmpty &&
        PasswordHasher.fingerprint(rows.first[0]! as String) == fingerprint;
  }

  Future<bool> deleteAccount(String userId, String passwordHash) =>
      _database.runTx((tx) async {
        final rows = await tx.execute(
          '''WITH removed AS (
        UPDATE users SET is_active = FALSE, name = 'Obrisani račun',
          email = user_id || '@deleted.invalid', password_hash = '',
          phone = NULL, city = NULL, avatar_url = NULL, email_verified = FALSE
        WHERE user_id = \$1 AND is_active AND NOT suspended AND password_hash = \$2
        RETURNING user_id
      ), closed AS (
        UPDATE item_reports SET status = 'CLOSED', closed_reason = 'NO_LONGER_LOOKING'
        WHERE user_id IN (SELECT user_id FROM removed) AND status = 'OPEN'
      ), settings AS (
        DELETE FROM user_settings WHERE user_id IN (SELECT user_id FROM removed)
      ), reads AS (
        DELETE FROM notification_reads WHERE user_id IN (SELECT user_id FROM removed)
      ), memberships AS (
        DELETE FROM group_members WHERE user_id IN (SELECT user_id FROM removed)
      ), conversations AS (
        DELETE FROM conversation_members WHERE user_id IN (SELECT user_id FROM removed)
      )
      SELECT user_id FROM removed''',
          parameters: [userId, passwordHash],
        );
        if (rows.isEmpty) return false;
        final left = await tx.execute(
          'DELETE FROM community_members WHERE user_id = \$1 '
          "AND role = 'admin' RETURNING community_id",
          parameters: [userId],
        );
        await tx.execute(
          'DELETE FROM community_members WHERE user_id = \$1',
          parameters: [userId],
        );
        for (final community in left) {
          await tx.execute(
            '''UPDATE community_members SET role = 'admin'
            WHERE id = (SELECT id FROM community_members WHERE community_id = \$1
              ORDER BY joined_at, id LIMIT 1)
            AND NOT EXISTS (SELECT 1 FROM community_members
              WHERE community_id = \$1 AND role = 'admin')''',
            parameters: [community[0]],
          );
        }
        return true;
      });
}

import '../config/database_connection.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import 'email_service.dart';
import 'jwt_service.dart';
import 'password_hasher.dart';

final _unknownUserHash = PasswordHasher.hash('lostly-unknown-user');

class AuthService {
  AuthService(this._repository, this._jwtService);

  final AuthRepository _repository;
  final JwtService _jwtService;
  final _emailService = EmailService();

  Future<void> requestPasswordReset(String email) async {
    final credentials = await _repository.findActiveUserByEmail(email);
    if (credentials == null) return;

    final token = _jwtService
        .forPasswordReset(credentials.passwordHash)
        .issue(credentials.user);
    final link = Uri.parse(
      '${environmentValue('PUBLIC_URL', 'http://localhost:8080')}'
      '/api/auth/reset-password',
    ).replace(queryParameters: {'email': email, 'token': token});
    await _emailService.sendPasswordReset(email, '$link');
  }

  Future<bool> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    final credentials = await _repository.findActiveUserByEmail(email);
    if (credentials == null) return false;

    final userId = _jwtService
        .forPasswordReset(credentials.passwordHash)
        .verify(token);
    if (userId != credentials.user.id) return false;

    return _repository.updatePassword(
      credentials.user.id,
      PasswordHasher.hash(newPassword),
    );
  }

  /// The new user and their token, or null when the email is taken.
  Future<({User user, String token})?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final passwordHash = PasswordHasher.hash(password);
    final user = await _repository.createUser(
      name: name,
      email: email,
      passwordHash: passwordHash,
    );
    return user == null
        ? null
        : (
            user: user,
            token: _jwtService.issue(user, passwordHash: passwordHash),
          );
  }

  /// The user and a token, or null when the email or password is wrong.
  Future<({User user, String token})?> login({
    required String email,
    required String password,
  }) async {
    final credentials = await _repository.findActiveUserByEmail(email);
    // Hash even for unknown emails so the response time doesn't reveal
    // which emails have an account.
    final valid = PasswordHasher.verify(
      password,
      credentials?.passwordHash ?? _unknownUserHash,
    );
    if (!valid || credentials == null) return null;
    return (
      user: credentials.user,
      token: _jwtService.issue(
        credentials.user,
        passwordHash: credentials.passwordHash,
      ),
    );
  }

  Future<User?> updateProfile({
    required String userId,
    required String name,
    required String? phone,
    required String? city,
    String? avatar,
  }) => _repository.updateProfile(
    userId: userId,
    name: name,
    phone: phone,
    city: city,
    avatar: avatar,
  );

  Future<bool> isActive(String userId, String password) =>
      _repository.isActive(userId, password);

  Future<bool> deleteAccount(String userId, String password) async {
    final credentials = await _repository.findActiveUserById(userId);
    if (credentials == null ||
        !PasswordHasher.verify(password, credentials.passwordHash)) {
      return false;
    }
    return _repository.deleteAccount(userId, credentials.passwordHash);
  }

  /// Changes the password and returns a fresh token, since tokens issued
  /// before the change stop working. Null when the current password is wrong.
  Future<String?> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final credentials = await _repository.findActiveUserById(userId);
    final passwordHash = PasswordHasher.hash(newPassword);
    if (credentials == null ||
        !PasswordHasher.verify(currentPassword, credentials.passwordHash) ||
        !await _repository.updatePassword(userId, passwordHash)) {
      return null;
    }
    return _jwtService.issue(credentials.user, passwordHash: passwordHash);
  }
}

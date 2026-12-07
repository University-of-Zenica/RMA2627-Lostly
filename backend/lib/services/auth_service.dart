import '../config/database_connection.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import 'email_service.dart';
import 'jwt_service.dart';
import 'password_hasher.dart';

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

  Future<User?> register({
    required String name,
    required String email,
    required String password,
  }) => _repository.createUser(
    name: name,
    email: email,
    passwordHash: PasswordHasher.hash(password),
  );

  Future<User?> login({required String email, required String password}) async {
    final credentials = await _repository.findActiveUserByEmail(email);
    if (credentials == null ||
        !PasswordHasher.verify(password, credentials.passwordHash)) {
      return null;
    }
    return credentials.user;
  }

  String issueToken(User user) => _jwtService.issue(user);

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

  Future<bool> isActive(String userId) => _repository.isActive(userId);

  Future<bool> deleteAccount(String userId, String password) async {
    final credentials = await _repository.findActiveUserById(userId);
    if (credentials == null ||
        !PasswordHasher.verify(password, credentials.passwordHash)) {
      return false;
    }
    return _repository.deleteAccount(userId, credentials.passwordHash);
  }

  Future<bool> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final credentials = await _repository.findActiveUserById(userId);
    if (credentials == null ||
        !PasswordHasher.verify(currentPassword, credentials.passwordHash)) {
      return false;
    }
    return _repository.updatePassword(userId, PasswordHasher.hash(newPassword));
  }
}

import '../models/user.dart';
import '../repositories/auth_repository.dart';
import 'jwt_service.dart';
import 'password_hasher.dart';

class AuthService {
  AuthService(this._repository, this._jwtService);

  final AuthRepository _repository;
  final JwtService _jwtService;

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
  }) => _repository.updateProfile(
    userId: userId,
    name: name,
    phone: phone,
    city: city,
  );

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

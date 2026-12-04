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

  Future<User?> updateName(String userId, String name) =>
      _repository.updateUserName(userId, name);
}

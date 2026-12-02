import '../models/user.dart';
import '../repositories/auth_repository.dart';
import 'password_hasher.dart';

class AuthService {
  AuthService(this._repository);

  final AuthRepository _repository;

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
}

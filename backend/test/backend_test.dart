import 'package:lostly_api/services/password_hasher.dart';
import 'package:test/test.dart';

void main() {
  test('password hashes are salted and verify without storing plaintext', () {
    const password = 'correct horse battery staple';
    final encodedHash = PasswordHasher.hash(password);

    expect(encodedHash, startsWith(r'pbkdf2_sha256$210000$'));
    expect(encodedHash, isNot(contains(password)));
    expect(PasswordHasher.verify(password, encodedHash), isTrue);
    expect(PasswordHasher.verify('incorrect password', encodedHash), isFalse);
  });
}

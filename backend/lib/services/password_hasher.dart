import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class PasswordHasher {
  static const _iterations = 210000;
  static const _keyLength = 32;

  static String hash(String password) {
    final secureRandom = Random.secure();
    final salt = List<int>.generate(16, (_) => secureRandom.nextInt(256));
    final derivedKey = _deriveKey(utf8.encode(password), salt, _iterations);
    return 'pbkdf2_sha256\$$_iterations\$'
        '${base64Url.encode(salt).replaceAll('=', '')}\$'
        '${base64Url.encode(derivedKey).replaceAll('=', '')}';
  }

  /// A short digest of a stored hash. Tokens carry it, so they stop working
  /// once the password (and so the hash) changes.
  static String fingerprint(String encodedHash) => base64Url
      .encode(sha256.convert(utf8.encode(encodedHash)).bytes.sublist(0, 12))
      .replaceAll('=', '');

  static bool verify(String password, String encodedHash) {
    final parts = encodedHash.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') return false;

    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < 100000 || iterations > 1000000) {
      return false;
    }

    try {
      final salt = base64Url.decode(base64Url.normalize(parts[2]));
      final expected = base64Url.decode(base64Url.normalize(parts[3]));
      final actual = _deriveKey(utf8.encode(password), salt, iterations);
      if (expected.length != actual.length) return false;

      var difference = 0;
      for (var index = 0; index < expected.length; index++) {
        difference |= expected[index] ^ actual[index];
      }
      return difference == 0;
    } on FormatException {
      return false;
    }
  }

  static List<int> _deriveKey(
    List<int> password,
    List<int> salt,
    int iterations,
  ) {
    final block = Uint8List(salt.length + 4)
      ..setRange(0, salt.length, salt)
      ..buffer.asByteData().setUint32(salt.length, 1, Endian.big);
    final hmac = Hmac(sha256, password);
    var u = hmac.convert(block).bytes;
    final result = List<int>.from(u);

    for (var iteration = 1; iteration < iterations; iteration++) {
      u = hmac.convert(u).bytes;
      for (var index = 0; index < _keyLength; index++) {
        result[index] ^= u[index];
      }
    }
    return result;
  }
}

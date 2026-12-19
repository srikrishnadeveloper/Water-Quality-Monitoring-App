import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

class PasswordSecurity {
  static const algorithm = 'pbkdf2-hmac-sha256';
  static const iterations = 600000;
  static const saltBytes = 16;
  static const hashBits = 256;

  static List<int> randomSalt() {
    final random = Random.secure();
    return List<int>.generate(saltBytes, (_) => random.nextInt(256));
  }

  static Future<Map<String, Object>> createVerifier(
    String password, {
    List<int>? nonce,
    int? iterationCount,
  }) async {
    final salt = nonce ?? randomSalt();
    final rounds = iterationCount ?? iterations;
    final key = await _algorithm(
      rounds,
    ).deriveKeyFromPassword(password: password, nonce: salt);
    final hash = await key.extractBytes();
    return {
      'passwordAlgorithm': algorithm,
      'passwordIterations': rounds,
      'passwordSalt': base64Encode(salt),
      'passwordHash': base64Encode(hash),
    };
  }

  static Future<bool> verifyPassword({
    required String password,
    required String saltBase64,
    required String expectedHashBase64,
    required int iterationCount,
  }) async {
    try {
      final salt = base64Decode(saltBase64);
      final expected = base64Decode(expectedHashBase64);
      final key = await _algorithm(
        iterationCount,
      ).deriveKeyFromPassword(password: password, nonce: salt);
      final actual = await key.extractBytes();
      return constantTimeEquals(actual, expected);
    } catch (_) {
      return false;
    }
  }

  static bool constantTimeEquals(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    var difference = 0;
    for (var index = 0; index < left.length; index += 1) {
      difference |= left[index] ^ right[index];
    }
    return difference == 0;
  }

  static Pbkdf2 _algorithm(int rounds) =>
      Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: rounds, bits: hashBits);
}

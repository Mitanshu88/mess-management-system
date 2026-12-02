import 'package:password_guard/password_guard.dart';

class PasswordService {
  PasswordService._();

  static Future<String> hashPassword(String password) async {
    if (password.isEmpty) {
      throw ArgumentError('Password cannot be empty.');
    }

    final result = await PasswordGuard.hash(
      password: password,
      algorithm: PasswordAlgorithm.argon2id,
      config: const Argon2Config(
        memory: 16384,
        iterations: 2,
        parallelism: 1,
      ),
    );

    return result.hash;
  }

  static Future<bool> verifyPassword({
    required String password,
    required String storedHash,
  }) async {
    if (password.isEmpty || storedHash.isEmpty) {
      return false;
    }

    return PasswordGuard.verify(
      password: password,
      hash: storedHash,
    );
  }

  static bool isPasswordPolicyValid(String password) {
    return password.length >= 8 &&
        password.length <= 128 &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password) &&
        RegExp(r'[0-9]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password);
  }
}

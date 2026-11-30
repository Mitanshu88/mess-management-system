import 'package:flutter_test/flutter_test.dart';
import 'package:armess_app/core/security/password_service.dart';

void main() {
  group('PasswordService Tests', () {
    const password = 'MessAdmin@2026';

    test('Should generate a password hash', () async {
      final hash = await PasswordService.hashPassword(password);

      expect(hash, isNotEmpty);
      expect(hash, isNot(equals(password)));
      expect(hash, contains('argon2id'));
    });

    test('Should generate different hashes for the same password', () async {
      final hash1 = await PasswordService.hashPassword(password);
      final hash2 = await PasswordService.hashPassword(password);

      expect(hash1, isNot(equals(hash2)));
    });

    test('Should verify the correct password', () async {
      final hash = await PasswordService.hashPassword(password);

      final result = await PasswordService.verifyPassword(
        password: password,
        storedHash: hash,
      );

      expect(result, isTrue);
    });

    test('Should reject an incorrect password', () async {
      final hash = await PasswordService.hashPassword(password);

      final result = await PasswordService.verifyPassword(
        password: 'WrongPassword@2026',
        storedHash: hash,
      );

      expect(result, isFalse);
    });

    test('Should enforce the approved password policy', () {
      expect(
        PasswordService.isPasswordPolicyValid('MessAdmin@2026'),
        isTrue,
      );

      expect(
        PasswordService.isPasswordPolicyValid('password'),
        isFalse,
      );

      expect(
        PasswordService.isPasswordPolicyValid('Short1!'),
        isFalse,
      );

      expect(
        PasswordService.isPasswordPolicyValid('PASSWORD123!'),
        isFalse,
      );
    });
  });
}

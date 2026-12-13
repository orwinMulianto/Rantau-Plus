import 'package:flutter_test/flutter_test.dart';
import 'package:rantau_plus/core/security/password_policy.dart';

void main() {
  group('PasswordPolicy', () {
    test('rejects passwords shorter than the backend minimum of 15', () {
      // 14 characters with an uppercase letter and a symbol.
      expect(
        PasswordPolicy.validate('Rantau!Plus202'),
        'Kata sandi minimal 15 karakter.',
      );
    });

    test('accepts 15 characters with an uppercase letter and a symbol', () {
      expect(PasswordPolicy.validate('Rantau!Plus2026'), isNull);
    });

    test('rejects passwords longer than 128 characters', () {
      expect(
        PasswordPolicy.validate('A!${'a' * 127}'),
        'Kata sandi maksimal 128 karakter.',
      );
    });

    test('still requires an uppercase letter and a symbol', () {
      expect(
        PasswordPolicy.validate('rantau!plus2026x'),
        'Sertakan minimal 1 huruf kapital (A–Z).',
      );
      expect(
        PasswordPolicy.validate('RantauPlus2026xx'),
        'Sertakan minimal 1 simbol, misalnya !, @, #, atau %.',
      );
    });

    test('rejects whitespace', () {
      expect(
        PasswordPolicy.validate('Rantau! Plus2026'),
        'Kata sandi tidak boleh mengandung spasi.',
      );
    });

    test('description states the 15–128 range', () {
      expect(PasswordPolicy.description, startsWith('15–128 karakter'));
    });
  });
}

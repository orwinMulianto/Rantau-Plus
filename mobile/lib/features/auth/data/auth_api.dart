import 'package:flutter/services.dart';
import 'package:rantau_plus/core/security/password_policy.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';

class AccountProfile {
  const AccountProfile({required this.name, required this.email});

  factory AccountProfile.fromJson(Map<String, dynamic> json) {
    return AccountProfile(
      name: json['name'] as String,
      email: json['email'] as String,
    );
  }

  final String name;
  final String email;
}

class AuthApi {
  const AuthApi(this.api);
  final RantauApi api;

  Future<void> _post(String path, Map<String, Object?> body) async {
    RantauApi.check(
      await api.request('POST', '/api/v1/auth/$path', body: body),
    );
  }

  Future<void> register(String email) =>
      _post('register', {'email': email.trim()});
  Future<void> resend(String email) =>
      _post('resend-verification', {'email': email.trim()});
  Future<void> verify({
    required String email,
    required String code,
    required String name,
    required String password,
  }) => _post('verify-email', {
    'email': email.trim(),
    'code': AuthValidation.code(code),
    'name': name.trim(),
    'password': password,
  });
  Future<void> forgot(String email) =>
      _post('forgot-password', {'email': email.trim()});
  Future<void> reset({
    required String email,
    required String code,
    required String password,
  }) => _post('reset-password', {
    'email': email.trim(),
    'code': AuthValidation.code(code),
    'password': password,
  });

  Future<AccountProfile> me() async {
    final response = await api.request('GET', '/api/v1/auth/me', private: true);

    return AccountProfile.fromJson(RantauApi.data(response));
  }
}

/// Keeps an email code field to six ASCII digits, also when a code is pasted.
final authCodeFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(AuthValidation.codeLength),
];

abstract final class AuthValidation {
  static String? email(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Email wajib diisi.';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
        ? null
        : 'Masukkan alamat email yang valid.';
  }

  static String? name(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nama lengkap wajib diisi.';
    if (RegExp(r'[\x00-\x1F\x7F-\x9F]').hasMatch(text)) {
      return 'Nama mengandung karakter yang tidak valid.';
    }
    return text.runes.length > 100 ? 'Nama maksimal 100 karakter.' : null;
  }

  static const passwordRules = PasswordPolicy.description;
  static String? password(String? value) => PasswordPolicy.validate(value);

  static const codeLength = 6;

  /// Email codes are six ASCII digits. Spaces and dashes from a pasted
  /// "123 456" or "123-456" are dropped; anything else is left in place so the
  /// validator rejects it.
  static String code(String value) => value.replaceAll(RegExp(r'[\s-]'), '');

  static String? codeError(String? value) =>
      RegExp(r'^[0-9]{6}$').hasMatch(code(value ?? ''))
      ? null
      : 'Masukkan 6 digit kode dari email.';
}

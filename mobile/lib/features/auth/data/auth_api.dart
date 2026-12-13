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
    required String token,
    required String name,
    required String password,
  }) => _post('verify-email', {
    'token': token.trim(),
    'name': name.trim(),
    'password': password,
  });
  Future<void> forgot(String email) =>
      _post('forgot-password', {'email': email.trim()});
  Future<void> reset(String token, String password) =>
      _post('reset-password', {'token': token.trim(), 'password': password});

  Future<void> resendVerification(String email) => resend(email);

  Future<void> verifyEmail({
    required String token,
    required String name,
    required String password,
  }) {
    return verify(token: token, name: name, password: password);
  }

  Future<void> forgotPassword(String email) => forgot(email);

  Future<void> resetPassword({
    required String token,
    required String password,
  }) {
    return reset(token, password);
  }

  Future<AccountProfile> me() async {
    final response = await api.request('GET', '/api/v1/auth/me', private: true);

    return AccountProfile.fromJson(RantauApi.data(response));
  }
}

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

  static String token(String value) {
    final text = value.trim();
    final uri = Uri.tryParse(text);
    if (uri != null) {
      try {
        if (uri.fragment.contains('token=')) {
          return (Uri.splitQueryString(uri.fragment)['token'] ?? '').trim();
        }
        if (uri.queryParameters.containsKey('token')) {
          return (uri.queryParameters['token'] ?? '').trim();
        }
      } on FormatException {
        return '';
      }
    }
    return text.contains('://') ? '' : text;
  }
}

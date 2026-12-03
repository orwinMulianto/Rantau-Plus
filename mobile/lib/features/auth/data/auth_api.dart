import '../../../core/network/rantau_api.dart';

class AccountProfile {
  const AccountProfile({required this.name, required this.email});

  factory AccountProfile.fromJson(Map<String, dynamic> json) => AccountProfile(
    name: json['name'] as String,
    email: json['email'] as String,
  );

  final String name;
  final String email;
}

/// Endpoint `/api/v1/auth/*` selain login, refresh, dan logout.
/// Kontrak: docs/autentikasi-backend.md.
class AuthApi {
  const AuthApi(this.api);

  final RantauApi api;

  Future<void> register(String email) =>
      _post('/api/v1/auth/register', {'email': email});

  Future<void> resendVerification(String email) =>
      _post('/api/v1/auth/resend-verification', {'email': email});

  Future<void> verifyEmail({
    required String token,
    required String name,
    required String password,
  }) => _post('/api/v1/auth/verify-email', {
    'token': token,
    'name': name,
    'password': password,
  });

  Future<void> forgotPassword(String email) =>
      _post('/api/v1/auth/forgot-password', {'email': email});

  Future<void> resetPassword({
    required String token,
    required String password,
  }) => _post('/api/v1/auth/reset-password', {
    'token': token,
    'password': password,
  });

  Future<AccountProfile> me() async {
    final response = await api.request('GET', '/api/v1/auth/me', private: true);
    return AccountProfile.fromJson(RantauApi.data(response));
  }

  Future<void> _post(String path, Map<String, Object?> body) async {
    RantauApi.check(await api.request('POST', path, body: body));
  }
}

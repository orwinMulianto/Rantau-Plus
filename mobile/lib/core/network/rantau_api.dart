import '../localization/app_language.dart';
import 'dart:convert';
import '../auth/token_store.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../storage/secure_session_store.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.message, this.statusCode, {this.code});

  final String message;
  final int statusCode;
  final String? code;
}

class RantauApi extends ChangeNotifier {
  RantauApi({
    required this.client,
    required this.baseUrl,
    SessionStore? sessionStore,
    TokenStore? tokens,
  }) : assert(
         sessionStore == null || tokens == null,
         'Gunakan salah satu: sessionStore atau tokens.',
       ),
       sessionStore = sessionStore ?? tokens;

  static const _sessionEnded = ApiFailure(
    'Sesi berakhir. Masuk kembali untuk melanjutkan.',
    401,
  );

  final http.Client client;
  final Uri baseUrl;
  final SessionStore? sessionStore;

  bool _rememberSession = false;
  ({String access, String refresh})? _session;
  Future<void>? _refreshing;

  bool get signedIn => _session != null;

  Future<void> login(
    String email,
    String password, {
    bool rememberMe = false,
    bool? remember,
  }) async {
    final response = await request(
      'POST',
      '/api/v1/auth/login',
      body: {'email': email.trim(), 'password': password},
    );

    await _storeTokens(data(response), remember: remember ?? rememberMe);
  }

  /// Memulihkan sesi menggunakan refresh token yang tersimpan.
  ///
  /// Token tetap disimpan jika terjadi gangguan jaringan.
  /// Token dihapus jika server menolak sesi dengan status 401.
  Future<bool> restoreSession() async {
    if (signedIn) {
      return true;
    }

    final refresh = await sessionStore?.readRefreshToken();

    if (refresh == null || refresh.isEmpty) {
      return false;
    }

    _rememberSession = true;

    try {
      await _renew(refresh);
      return signedIn;
    } on ApiFailure catch (error) {
      if (error.statusCode == 401) {
        return false;
      }

      rethrow;
    }
  }

  /// Kompatibilitas untuk pemanggil lama.
  Future<bool> restore() => restoreSession();

  /// Mencabut sesi di server dan membersihkan sesi lokal.
  Future<void> logout() async {
    try {
      if (signedIn) {
        final response = await request(
          'POST',
          '/api/v1/auth/logout',
          private: true,
        );

        check(response);
      }
    } finally {
      await clearSession();
    }
  }

  Future<void> clearSession() async {
    final wasSignedIn = signedIn;

    try {
      await sessionStore?.clear();
    } finally {
      _session = null;
      _rememberSession = false;

      if (wasSignedIn) {
        notifyListeners();
      }
    }
  }

  /// [headers] adds request-specific headers such as `Idempotency-Key`. They
  /// cannot replace the auth, language, or content headers set by the client.
  Future<http.Response> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool private = false,
    Map<String, String> headers = const {},
  }) async {
    if (!private) {
      return _send(method, path, body, headers: headers);
    }

    final session = _session;

    if (session == null) {
      throw const ApiFailure('Masuk kembali untuk melanjutkan.', 401);
    }

    var response = await _send(
      method,
      path,
      body,
      token: session.access,
      headers: headers,
    );

    if (response.statusCode == 401) {
      if (_session == session) {
        _refreshing ??= _renew(session.refresh).whenComplete(() {
          _refreshing = null;
        });

        await _refreshing;
      }

      final access = _session?.access;

      if (access != null) {
        response = await _send(
          method,
          path,
          body,
          token: access,
          headers: headers,
        );

        if (response.statusCode == 401 && _session?.access == access) {
          await clearSession();
        }
      }

      if (response.statusCode == 401) {
        throw _sessionEnded;
      }
    }

    return response;
  }

  Future<void> _renew(String refresh) async {
    try {
      final response = await _send('POST', '/api/v1/auth/refresh', {
        'refresh_token': refresh,
      });

      await _storeTokens(data(response), remember: _rememberSession);
    } on ApiFailure catch (error) {
      if (error.statusCode == 401) {
        await clearSession();
        throw _sessionEnded;
      }

      rethrow;
    }
  }

  Future<void> _storeTokens(
    Map<String, dynamic> payload, {
    required bool remember,
  }) async {
    final access = payload['access_token'];
    final refresh = payload['refresh_token'];

    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty) {
      throw const ApiFailure('Respons sesi tidak valid. Coba lagi.', 502);
    }

    final store = sessionStore;

    if (remember) {
      if (store == null) {
        throw const SessionStorageFailure();
      }

      await store.writeRefreshToken(refresh);
    } else {
      // Hapus sesi akun sebelumnya sebelum menerima login sementara.
      await store?.clear();
    }

    final wasSignedIn = signedIn;

    _rememberSession = remember;
    _session = (access: access, refresh: refresh);

    if (!wasSignedIn) {
      notifyListeners();
    }
  }

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, Object?>? body, {
    String? token,
    Map<String, String> headers = const {},
  }) async {
    final request = http.Request(method, baseUrl.resolve(path));

    request.headers.addAll(headers);
    request.headers['Accept'] = 'application/json';
    request.headers['Accept-Language'] =
        AppLanguage.instance.locale.languageCode;

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    return (() async {
      final response = await client.send(request);
      return http.Response.fromStream(response);
    })().timeout(const Duration(seconds: 10));
  }

  static void check(http.Response response) {
    final status = response.statusCode;

    if (status >= 200 && status < 300) {
      return;
    }

    String? message;
    String? code;

    try {
      final payload = jsonDecode(utf8.decode(response.bodyBytes));

      if (payload case {'error': {'message': final String error}}) {
        message = error;

        if (payload['error']['code'] case final String value) {
          code = value;
        }
      }
    } on FormatException {
      // Gunakan pesan cadangan jika respons bukan JSON.
    }

    throw ApiFailure(
      message ?? 'Permintaan gagal. Coba lagi.',
      status,
      code: code,
    );
  }

  static Map<String, dynamic> data(http.Response response) {
    check(response);

    final payload =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

    return payload['data'] as Map<String, dynamic>;
  }
}

/// Pesan yang aman ditampilkan kepada pengguna.
String describeError(Object error) {
  if (error is ApiFailure) {
    return error.message;
  }

  if (error is SessionStorageFailure) {
    return 'Penyimpanan sesi gagal diakses. Coba lagi.';
  }

  return 'Gagal terhubung. Periksa koneksi lalu coba lagi.';
}

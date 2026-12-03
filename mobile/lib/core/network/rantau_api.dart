import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../auth/token_store.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.message, this.statusCode);

  final String message;
  final int statusCode;
}

const _sessionEnded = ApiFailure(
  'Sesi berakhir. Masuk kembali untuk melanjutkan.',
  401,
);

/// Klien API Go. Memberi tahu pendengar saat status masuk berubah.
class RantauApi extends ChangeNotifier {
  RantauApi({required this.client, required this.baseUrl, TokenStore? tokens})
    : tokens = tokens ?? MemoryTokenStore();

  final http.Client client;
  final Uri baseUrl;
  final TokenStore tokens;
  ({String access, String refresh})? _session;
  Future<void>? _refreshing;
  bool _remember = false;

  bool get signedIn => _session != null;

  /// Dengan [remember], refresh token disimpan agar sesi pulih saat aplikasi
  /// dibuka lagi. Tanpanya, token lama di perangkat dihapus.
  Future<void> login(
    String email,
    String password, {
    bool remember = false,
  }) async {
    final response = await request(
      'POST',
      '/api/v1/auth/login',
      body: {'email': email, 'password': password},
    );
    final payload = data(response);
    _remember = remember;
    if (!remember) await tokens.clear();
    await _storeTokens(payload);
  }

  /// Memulihkan sesi dari refresh token tersimpan. Bernilai false jika tidak
  /// ada sesi tersimpan atau server menolaknya. Gangguan jaringan diteruskan
  /// sebagai error agar pengguna bisa mencoba lagi tanpa kehilangan sesi.
  Future<bool> restore() async {
    if (signedIn) return true;
    final refresh = await tokens.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    _remember = true;
    try {
      await _renew(refresh);
    } on ApiFailure catch (error) {
      if (error.statusCode == 401) return false;
      rethrow;
    }
    return signedIn;
  }

  /// Mencabut sesi di server bila bisa, lalu selalu menghapus sesi lokal.
  Future<void> logout() async {
    if (!signedIn) return;
    try {
      check(await request('POST', '/api/v1/auth/logout', private: true));
    } catch (_) {
      // Sesi lokal tetap dihapus walau server tidak terjangkau.
    }
    if (signedIn) _expire();
  }

  Future<http.Response> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool private = false,
  }) async {
    if (!private) return _send(method, path, body);
    final session = _session;
    if (session == null) {
      throw const ApiFailure('Masuk kembali untuk melanjutkan.', 401);
    }
    var response = await _send(method, path, body, token: session.access);
    if (response.statusCode == 401) {
      if (_session == session) {
        _refreshing ??= _renew(session.refresh).whenComplete(() {
          _refreshing = null;
        });
        await _refreshing;
      }
      final access = _session?.access;
      if (access != null) {
        response = await _send(method, path, body, token: access);
        if (response.statusCode == 401 && _session?.access == access) {
          _expire();
        }
      }
      if (response.statusCode == 401) throw _sessionEnded;
    }
    return response;
  }

  Future<void> _renew(String refresh) async {
    try {
      final response = await _send('POST', '/api/v1/auth/refresh', {
        'refresh_token': refresh,
      });
      await _storeTokens(data(response));
    } on ApiFailure catch (error) {
      if (error.statusCode == 401) {
        _expire();
        throw _sessionEnded;
      }
      rethrow;
    }
  }

  Future<void> _storeTokens(Map<String, dynamic> payload) async {
    final wasSignedIn = signedIn;
    final refresh = payload['refresh_token'] as String;
    _session = (access: payload['access_token'] as String, refresh: refresh);
    // Refresh token berganti setiap dipakai, jadi salinan tersimpan diperbarui.
    if (_remember) await tokens.writeRefreshToken(refresh);
    if (!wasSignedIn) notifyListeners();
  }

  void _expire() {
    _session = null;
    _remember = false;
    unawaited(tokens.clear());
    notifyListeners();
  }

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, Object?>? body, {
    String? token,
  }) async {
    final request = http.Request(method, baseUrl.resolve(path));
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    return (() async {
      return http.Response.fromStream(await client.send(request));
    })().timeout(const Duration(seconds: 10));
  }

  static void check(http.Response response) {
    final status = response.statusCode;
    if (status >= 200 && status < 300) return;
    String? message;
    try {
      final payload = jsonDecode(utf8.decode(response.bodyBytes));
      if (payload case {'error': {'message': final String error}}) {
        message = error;
      }
    } on FormatException {
      // Respond with the fallback below when the server returns plain text.
    }
    throw ApiFailure(message ?? 'Permintaan gagal. Coba lagi.', status);
  }

  static Map<String, dynamic> data(http.Response response) {
    check(response);
    final payload =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return payload['data'] as Map<String, dynamic>;
  }
}

/// Pesan yang aman ditampilkan untuk error dari [RantauApi].
String describeError(Object error) => error is ApiFailure
    ? error.message
    : 'Gagal terhubung. Periksa koneksi lalu coba lagi.';

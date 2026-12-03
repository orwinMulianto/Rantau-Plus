import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../storage/secure_session_store.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.message, this.statusCode);

  final String message;
  final int statusCode;
}

class RantauApi {
  RantauApi({
    required this.client,
    required this.baseUrl,
    this.sessionStore,
  });

  final http.Client client;
  final Uri baseUrl;
  final SessionStore? sessionStore;
  bool _rememberSession = false;
  ({String access, String refresh})? _session;
  Future<void>? _refreshing;
  bool _remember = false;

  bool get signedIn => _session != null;

  Future<void> login(
    String email,
    String password, {
    bool rememberMe = false,
  }) async {
    final response = await request(
      'POST',
      '/api/v1/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    await _storeTokens(data(response), remember: rememberMe);
  }

  // Restore before displaying protected pages. Transient failures retain
  // the saved token and can be retried without signing the user out.
  Future<bool> restoreSession() async {
    if (signedIn) return true;
    final refresh = await sessionStore?.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    _rememberSession = true;
    try {
      await _renew(refresh);
      return signedIn;
    } on ApiFailure catch (error) {
      if (error.statusCode == 401) return false;
      rethrow;
    }
  }

  Future<void> clearSession() async {
    _session = null;
    _rememberSession = false;
    await sessionStore?.clear();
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
          await clearSession();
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
      await _storeTokens(data(response), remember: _rememberSession);
    } on ApiFailure catch (error) {
      if (error.statusCode == 401) {
        await clearSession();
        throw const ApiFailure(
          'Sesi berakhir. Masuk kembali untuk melanjutkan.',
          401,
        );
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
    if (access is! String || access.isEmpty ||
        refresh is! String || refresh.isEmpty) {
      throw const ApiFailure('Respons sesi tidak valid. Coba lagi.', 502);
    }
    final store = sessionStore;
    if (remember) {
      if (store == null) throw const SessionStorageFailure();
      await store.writeRefreshToken(refresh);
    } else {
      // Clear any older saved account before accepting a temporary login.
      await store?.clear();
    }
    _rememberSession = remember;
    _session = (access: access, refresh: refresh);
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

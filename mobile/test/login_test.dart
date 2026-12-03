import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/storage/secure_session_store.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/features/auth/presentation/login_page.dart';

class _MemoryStore implements SessionStore {
  String? refresh;
  bool failWrites = false;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> writeRefreshToken(String token) async {
    if (failWrites) throw const SessionStorageFailure();
    refresh = token;
  }

  @override
  Future<void> clear() async {
    refresh = null;
  }
}

http.Response _tokens(String access, String refresh) => http.Response(
  jsonEncode({
    'data': {'access_token': access, 'refresh_token': refresh},
  }),
  200,
  headers: {'content-type': 'application/json'},
);

http.Response _unauthorized() => http.Response(
  jsonEncode({
    'error': {'message': 'Email atau kata sandi tidak sesuai.'},
  }),
  401,
);

RantauApi _api(
  _MemoryStore store,
  Future<http.Response> Function(http.Request) handler,
) {
  final client = MockClient(handler);
  addTearDown(client.close);
  return RantauApi(
    client: client,
    baseUrl: Uri.parse('https://example.test'),
    sessionStore: store,
  );
}

void main() {
  test('remembered login stores and rotates refresh token after restart', () async {
    final store = _MemoryStore();
    final first = _api(store, (request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['email'], 'test@example.test');
      expect(body['password'], ' test password ');
      return _tokens('access-1', 'refresh-1');
    });
    await first.login(
      ' test@example.test ',
      ' test password ',
      rememberMe: true,
    );
    expect(first.signedIn, isTrue);
    expect(store.refresh, 'refresh-1');

    final reopened = _api(store, (request) async {
      expect(request.url.path, '/api/v1/auth/refresh');
      expect(jsonDecode(request.body), {'refresh_token': 'refresh-1'});
      return _tokens('access-2', 'refresh-2');
    });
    expect(await reopened.restoreSession(), isTrue);
    expect(store.refresh, 'refresh-2');
  });

  test('remembered login reports storage failure instead of false success',
      () async {
    final store = _MemoryStore()..failWrites = true;
    final api = _api(store, (_) async => _tokens('access', 'refresh'));
    await expectLater(
      api.login('test@example.test', 'password', rememberMe: true),
      throwsA(isA<SessionStorageFailure>()),
    );
    expect(api.signedIn, isFalse);
    expect(store.refresh, isNull);
  });

  test('temporary login clears an older saved account', () async {
    final store = _MemoryStore()..refresh = 'old-account';
    final api = _api(store, (_) async => _tokens('access', 'refresh'));
    await api.login('test@example.test', 'password');
    expect(api.signedIn, isTrue);
    expect(store.refresh, isNull);

    var requests = 0;
    final reopened = _api(store, (_) async {
      requests++;
      return _tokens('unused', 'unused');
    });
    expect(await reopened.restoreSession(), isFalse);
    expect(requests, 0);
  });

  test('failed login does not create a session or overwrite stored account',
      () async {
    final store = _MemoryStore()..refresh = 'existing-account';
    final api = _api(store, (_) async => _unauthorized());
    await expectLater(
      api.login('test@example.test', 'wrong', rememberMe: true),
      throwsA(isA<ApiFailure>()),
    );
    expect(api.signedIn, isFalse);
    expect(store.refresh, 'existing-account');
  });

  test('expired refresh token is cleared and returns to login', () async {
    final store = _MemoryStore()..refresh = 'expired';
    final api = _api(store, (_) async => _unauthorized());
    expect(await api.restoreSession(), isFalse);
    expect(api.signedIn, isFalse);
    expect(store.refresh, isNull);
  });

  test('network failure during restore keeps refresh token for retry', () async {
    final store = _MemoryStore()..refresh = 'still-saved';
    final api = _api(store, (_) async {
      throw http.ClientException('offline');
    });
    await expectLater(
      api.restoreSession(),
      throwsA(isA<http.ClientException>()),
    );
    expect(api.signedIn, isFalse);
    expect(store.refresh, 'still-saved');
  });

  test('concurrent expired requests share one refresh and save rotated token',
      () async {
    final store = _MemoryStore();
    final refreshResponse = Completer<http.Response>();
    final refreshStarted = Completer<void>();
    final expiredRequestsArrived = Completer<void>();
    var refreshCalls = 0;
    var expiredRequests = 0;
    final api = _api(store, (request) async {
      if (request.url.path == '/api/v1/auth/login') {
        return _tokens('expired-access', 'refresh-1');
      }
      if (request.url.path == '/api/v1/auth/refresh') {
        refreshCalls++;
        if (!refreshStarted.isCompleted) refreshStarted.complete();
        return refreshResponse.future;
      }
      if (request.headers['authorization'] == 'Bearer expired-access') {
        expiredRequests++;
        if (expiredRequests == 2) expiredRequestsArrived.complete();
        return _unauthorized();
      }
      expect(request.headers['authorization'], 'Bearer new-access');
      return http.Response('{}', 200);
    });
    await api.login('test@example.test', 'password', rememberMe: true);
    final first = api.request('GET', '/private/one', private: true);
    final second = api.request('GET', '/private/two', private: true);
    await Future.wait([refreshStarted.future, expiredRequestsArrived.future]);
    refreshResponse.complete(_tokens('new-access', 'refresh-2'));
    final responses = await Future.wait([first, second]);
    expect(responses.map((response) => response.statusCode), everyElement(200));
    expect(refreshCalls, 1);
    expect(store.refresh, 'refresh-2');
  });

  Future<void> showLogin(
    WidgetTester tester,
    RantauApi api, {
    VoidCallback? onAuthenticated,
  }) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: LoginPage(
          api: api,
          onAuthenticated: onAuthenticated ?? () {},
          onForgotPassword: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('empty form shows field errors without calling API', (tester) async {
    var requests = 0;
    final api = _api(_MemoryStore(), (_) async {
      requests++;
      return _unauthorized();
    });
    await showLogin(tester, api);
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
    expect(requests, 0);
  });

  testWidgets('server rejection shows its message and allows retry',
      (tester) async {
    var success = 0;
    final api = _api(_MemoryStore(), (_) async => _unauthorized());
    await showLogin(tester, api, onAuthenticated: () => success++);
    await tester.enterText(
      find.byKey(const Key('login-email')), 'test@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')), 'wrong password',
    );
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Email atau kata sandi tidak sesuai.'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('login-submit'))).onPressed,
      isNotNull,
    );
    expect(success, 0);
  });

  testWidgets('password visibility toggles without changing input',
      (tester) async {
    final api = _api(_MemoryStore(), (_) async => _unauthorized());
    await showLogin(tester, api);
    final field = find.byKey(const Key('login-password'));
    await tester.enterText(field, 'unchanged password');
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    final editable = find.descendant(
      of: field,
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(editable).obscureText, isFalse);
    expect(
      tester.widget<TextField>(editable).controller!.text,
      'unchanged password',
    );
    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pump();
    expect(tester.widget<TextField>(editable).obscureText, isTrue);
  });

  testWidgets('busy login prevents duplicate requests and forwards remember choice',
      (tester) async {
    final response = Completer<http.Response>();
    final store = _MemoryStore();
    var requests = 0;
    var success = 0;
    final api = _api(store, (_) async {
      requests++;
      return response.future;
    });
    await showLogin(tester, api, onAuthenticated: () => success++);
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'test@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'password',
    );
    await tester.tap(find.byKey(const Key('login-remember')));
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    expect(requests, 1);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('login-submit'))).onPressed,
      isNull,
    );
    response.complete(_tokens('access', 'refresh'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(success, 1);
    expect(store.refresh, 'refresh');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

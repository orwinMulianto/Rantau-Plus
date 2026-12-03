import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rantau_plus/app/rantau_app.dart';
import 'package:rantau_plus/core/auth/token_store.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary_api.dart';

import 'test_helpers.dart';

const _signInTitle = 'Selamat datang kembali';
const _password = 'a long test password';

typedef _Handler = Future<http.Response?> Function(http.Request request);

/// Menjalankan aplikasi dengan backend tiruan. [handle] mengembalikan null
/// untuk permintaan yang tidak diharapkan.
Future<List<String>> _launch(
  WidgetTester tester, {
  required TokenStore store,
  required _Handler handle,
}) async {
  tester.useTallScreen();
  final calls = <String>[];
  final client = MockClient((request) async {
    calls.add('${request.method} ${request.url.path}');
    final response = await handle(request);
    if (response == null) {
      fail('Unexpected request ${request.method} ${request.url.path}');
    }
    return response;
  });
  addTearDown(client.close);
  await tester.pumpWidget(
    RantauApp(
      summaryApi: FinanceSummaryApi(client: client, baseUrl: testBaseUrl),
      api: RantauApi(client: client, baseUrl: testBaseUrl, tokens: store),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}

Map<String, dynamic> _body(http.Request request) =>
    jsonDecode(request.body) as Map<String, dynamic>;

void main() {
  testWidgets('remembered session is restored and rotated on launch', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-stored');
    await _launch(
      tester,
      store: store,
      handle: (request) async => switch (request.url.path) {
        '/api/v1/auth/refresh' => () {
          expect(_body(request), {'refresh_token': 'refresh-stored'});
          return payload(tokens('rotated'));
        }(),
        '/api/v1/finance/summary' => http.Response('', 204),
        _ => null,
      },
    );

    expect(find.text(_signInTitle), findsNothing);
    expect(find.text('Beranda'), findsOneWidget);
    expect(store.refreshToken, 'refresh-rotated');
  });

  testWidgets('rejected stored session falls back to sign in and is cleared', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-revoked');
    await _launch(
      tester,
      store: store,
      handle: (request) async => request.url.path == '/api/v1/auth/refresh'
          ? apiError(401, 'INVALID_SESSION', 'Sesi tidak valid.')
          : null,
    );

    expect(find.text(_signInTitle), findsOneWidget);
    expect(store.refreshToken, isNull);
  });

  testWidgets('offline launch keeps the stored session and offers retry', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-stored');
    var online = false;
    await _launch(
      tester,
      store: store,
      handle: (request) async {
        switch (request.url.path) {
          case '/api/v1/auth/refresh':
            if (!online) throw http.ClientException('offline');
            return payload(tokens('rotated'));
          case '/api/v1/finance/summary':
            return http.Response('', 204);
        }
        return null;
      },
    );

    expect(
      find.text('Gagal terhubung. Periksa koneksi lalu coba lagi.'),
      findsOneWidget,
    );
    expect(store.refreshToken, 'refresh-stored');

    online = true;
    await tester.tapText('Coba lagi');
    expect(find.text('Beranda'), findsOneWidget);
  });

  testWidgets('sign in without remember me, view profile, then log out', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-old-account');
    var loggedOut = false;
    final calls = await _launch(
      tester,
      store: store,
      handle: (request) async => switch ((request.method, request.url.path)) {
        ('POST', '/api/v1/auth/refresh') => apiError(
          401,
          'INVALID_SESSION',
          'Sesi tidak valid.',
        ),
        ('POST', '/api/v1/auth/login') => () {
          expect(_body(request), {
            'email': 'piper@example.test',
            'password': _password,
          });
          return payload(tokens('login'));
        }(),
        ('GET', '/api/v1/finance/summary') => http.Response('', 204),
        ('GET', '/api/v1/auth/me') => () {
          expect(request.headers['authorization'], 'Bearer access-login');
          return payload({
            'name': 'Piper Rantau',
            'email': 'piper@example.test',
          });
        }(),
        ('POST', '/api/v1/auth/logout') => () {
          expect(request.headers['authorization'], 'Bearer access-login');
          loggedOut = true;
          return http.Response('', 204);
        }(),
        _ => null,
      },
    );

    await tester.tapText('Masuk');
    expect(find.text('Masukkan email yang valid.'), findsOneWidget);
    expect(calls, isNot(contains('POST /api/v1/auth/login')));

    await tester.enter('Email', ' piper@example.test ');
    await tester.enter('Kata sandi', _password);
    await tester.tapText('Ingat saya');
    await tester.tapOn(find.widgetWithText(FilledButton, 'Masuk'));
    expect(find.text('Beranda'), findsOneWidget);
    expect(store.refreshToken, isNull);

    await tester.tapText('Profil');
    expect(find.text('Piper Rantau'), findsOneWidget);
    expect(find.text('PR'), findsOneWidget);

    await tester.tapText('Keluar');
    await tester.tapOn(find.widgetWithText(TextButton, 'Keluar'));
    expect(loggedOut, isTrue);
    expect(find.text(_signInTitle), findsOneWidget);
  });

  testWidgets('register, verify email, and sign in with a remembered session', (
    tester,
  ) async {
    final store = MemoryTokenStore();
    final calls = await _launch(
      tester,
      store: store,
      handle: (request) async => switch ((request.method, request.url.path)) {
        ('POST', '/api/v1/auth/register') => () {
          expect(_body(request), {'email': 'baru@example.test'});
          return http.Response('', 202);
        }(),
        ('POST', '/api/v1/auth/resend-verification') => http.Response('', 202),
        ('POST', '/api/v1/auth/verify-email') => () {
          expect(_body(request), {
            'token': 'token-dari-email',
            'name': 'Mahasiswa Baru',
            'password': _password,
          });
          return http.Response('', 204);
        }(),
        ('POST', '/api/v1/auth/login') => payload(tokens('new')),
        ('GET', '/api/v1/finance/summary') => http.Response('', 204),
        _ => null,
      },
    );

    await tester.tapText('Daftar');
    await tester.enter('Nama', 'Mahasiswa Baru');
    await tester.enter('Email', 'baru@example.test');
    await tester.enter('Kata sandi', 'terlalu pendek');
    await tester.enter('Konfirmasi kata sandi', 'berbeda');
    await tester.tapOn(find.widgetWithText(FilledButton, 'Daftar'));
    expect(find.text('Kata sandi minimal 15 karakter.'), findsOneWidget);
    expect(find.text('Konfirmasi kata sandi berbeda.'), findsOneWidget);
    expect(
      find.text('Setujui syarat dan ketentuan untuk melanjutkan.'),
      findsOneWidget,
    );
    expect(calls, isEmpty);

    await tester.enter('Kata sandi', _password);
    await tester.enter('Konfirmasi kata sandi', _password);
    await tester.tapOn(find.byType(CheckboxListTile));
    await tester.tapOn(find.widgetWithText(FilledButton, 'Daftar'));
    expect(find.text('Verifikasi email'), findsOneWidget);

    await tester.tapText('Kirim ulang token');
    expect(
      find.text('Token baru dikirim. Cek kotak masuk atau folder spam.'),
      findsOneWidget,
    );

    await tester.enter('Token verifikasi', ' token-dari-email ');
    await tester.tapText('Verifikasi dan masuk');
    expect(find.text('Beranda'), findsOneWidget);
    expect(store.refreshToken, 'refresh-new');
    expect(calls, [
      'POST /api/v1/auth/register',
      'POST /api/v1/auth/resend-verification',
      'POST /api/v1/auth/verify-email',
      'POST /api/v1/auth/login',
      'GET /api/v1/finance/summary',
    ]);
  });

  testWidgets('forgot and reset password return to sign in', (tester) async {
    await _launch(
      tester,
      store: MemoryTokenStore(),
      handle: (request) async => switch ((request.method, request.url.path)) {
        ('POST', '/api/v1/auth/forgot-password') => http.Response('', 202),
        ('POST', '/api/v1/auth/reset-password') => () {
          expect(_body(request), {
            'token': 'reset-token',
            'password': _password,
          });
          return http.Response('', 204);
        }(),
        _ => null,
      },
    );

    await tester.tapText('Lupa kata sandi?');
    await tester.enter('Email', 'piper@example.test');
    await tester.tapText('Kirim token reset');
    expect(find.text('Buat kata sandi baru'), findsOneWidget);

    await tester.enter('Token reset', 'reset-token');
    await tester.enter('Kata sandi baru', _password);
    await tester.enter('Konfirmasi kata sandi baru', _password);
    await tester.tapText('Simpan kata sandi baru');
    expect(find.text(_signInTitle), findsOneWidget);
    expect(
      find.text('Kata sandi diperbarui. Masuk dengan kata sandi baru.'),
      findsOneWidget,
    );
  });

  testWidgets('server errors are shown on the sign in form', (tester) async {
    await _launch(
      tester,
      store: MemoryTokenStore(),
      handle: (request) async => request.url.path == '/api/v1/auth/login'
          ? apiError(401, 'INVALID_CREDENTIALS', 'Kredensial tidak valid.')
          : null,
    );

    await tester.enter('Email', 'piper@example.test');
    await tester.enter('Kata sandi', 'salah');
    await tester.tapOn(find.widgetWithText(FilledButton, 'Masuk'));
    expect(find.text('Kredensial tidak valid.'), findsOneWidget);
    expect(find.text(_signInTitle), findsOneWidget);
  });

  testWidgets('demo mode shows demo data and leads back to sign in', (
    tester,
  ) async {
    await _launch(
      tester,
      store: MemoryTokenStore(),
      handle: (request) async =>
          request.url.path == '/api/v1/demo/finance/summary'
          ? payload(_demoSummary)
          : null,
    );

    await tester.tapText('Lihat demo');
    expect(find.textContaining('Data demo'), findsOneWidget);
    expect(find.text('Waspada'), findsOneWidget);

    await tester.tapOn(find.bySemanticsLabel('Catat'));
    expect(
      find.text('Masuk untuk mencatat pemasukan dan pengeluaranmu.'),
      findsOneWidget,
    );
    await tester.tapText('Masuk atau daftar');
    expect(find.text(_signInTitle), findsOneWidget);
  });

  testWidgets('tabs switch between home and placeholders', (tester) async {
    await _launch(
      tester,
      store: MemoryTokenStore('refresh-stored'),
      handle: (request) async => switch (request.url.path) {
        '/api/v1/auth/refresh' => payload(tokens('rotated')),
        '/api/v1/finance/summary' => http.Response('', 204),
        _ => null,
      },
    );

    await tester.tapText('Transaksi');
    expect(find.text('Segera hadir'), findsOneWidget);
    await tester.tapText('Rencana');
    expect(
      find.text('Daftar tagihan dan pengingat sedang disiapkan.'),
      findsOneWidget,
    );
    await tester.tapText('Beranda');
    expect(
      find.text(
        'Isi Financial Setup untuk melihat dana tersedia dan batas harian.',
      ),
      findsOneWidget,
    );
  });
}

const _demoSummary = <String, Object?>{
  'currency': 'IDR',
  'period': {
    'as_of_date': '2026-11-18',
    'next_income_date': '2026-12-08',
    'remaining_days': 20,
  },
  'available_funds': 1300000,
  'safe_to_spend_daily': 65000,
  'runway_days': 16.25,
  'average_daily_spending': 80000,
  'projected_balance': -300000,
  'unpaid_obligations': 0,
  'reserve': 0,
  'risk_status': 'WASPADA',
};

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/app/rantau_app.dart';
import 'package:rantau_plus/core/auth/token_store.dart';

import 'test_helpers.dart';

// Alur aplikasi utuh: pemulihan sesi, sambutan, masuk/daftar, Financial Setup,
// lalu aplikasi utama (RantauApp).

const _welcomeAction = 'Mulai';
const _signInTitle = 'Selamat Datang Kembali';
const _password = 'Rantau-Plus#2026';

Finder get _mainApp => find.byType(RantauApp);

void main() {
  testWidgets('remembered session is restored and rotated on launch', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-stored');
    await launchFrontend(
      tester,
      store: store,
      handle: (request) {
        if (request.url.path == '/api/v1/auth/refresh') {
          expect(jsonBody(request), {'refresh_token': 'refresh-stored'});
          return payload(tokens('rotated'));
        }
        return signedInResponse(request);
      },
    );

    expect(_mainApp, findsOneWidget);
    expect(find.text('Halo, Piper Rantau'), findsOneWidget);
    expect(store.refreshToken, 'refresh-rotated');
  });

  testWidgets('rejected stored session falls back to welcome and is cleared', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-revoked');
    await launchFrontend(
      tester,
      store: store,
      handle: (request) => request.url.path == '/api/v1/auth/refresh'
          ? apiError(401, 'INVALID_SESSION', 'Sesi tidak valid.')
          : null,
    );

    expect(find.text(_welcomeAction), findsOneWidget);
    expect(_mainApp, findsNothing);
    expect(store.refreshToken, isNull);
  });

  testWidgets('offline launch keeps the stored session and offers retry', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-stored');
    var online = false;
    await launchFrontend(
      tester,
      store: store,
      handle: (request) {
        if (request.url.path == '/api/v1/auth/refresh') {
          if (!online) throw http.ClientException('offline');
          return payload(tokens('rotated'));
        }
        return signedInResponse(request);
      },
    );

    expect(find.text('Belum Dapat Melanjutkan'), findsOneWidget);
    expect(
      find.text('Tidak dapat terhubung. Periksa koneksi lalu coba lagi.'),
      findsOneWidget,
    );
    expect(store.refreshToken, 'refresh-stored');

    online = true;
    await tester.tapText('Coba Lagi');
    expect(_mainApp, findsOneWidget);
    expect(store.refreshToken, 'refresh-rotated');
  });

  testWidgets('sign in without remember me, view profile, then log out', (
    tester,
  ) async {
    final store = MemoryTokenStore('refresh-old-account');
    var loggedOut = false;
    final calls = await launchFrontend(
      tester,
      store: store,
      handle: (request) => switch ((request.method, request.url.path)) {
        ('POST', '/api/v1/auth/refresh') => apiError(
          401,
          'INVALID_SESSION',
          'Sesi tidak valid.',
        ),
        ('POST', '/api/v1/auth/login') => () {
          expect(jsonBody(request), {
            'email': 'piper@example.test',
            'password': _password,
          });
          return payload(tokens('login'));
        }(),
        ('POST', '/api/v1/auth/logout') => () {
          expect(request.headers['authorization'], 'Bearer access-login');
          loggedOut = true;
          return http.Response('', 204);
        }(),
        _ => () {
          expect(request.headers['authorization'], 'Bearer access-login');
          return signedInResponse(request);
        }(),
      },
    );

    await tester.tapText('Masuk');
    expect(find.text(_signInTitle), findsOneWidget);
    await tester.tapKey('login-submit');
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(calls, isNot(contains('POST /api/v1/auth/login')));

    await tester.enterKey('login-email', ' piper@example.test ');
    await tester.enterKey('login-password', _password);
    await tester.tapKey('login-submit');
    expect(_mainApp, findsOneWidget);
    // Masuk tanpa "Ingat saya" juga menghapus akun lama yang tersimpan.
    expect(store.refreshToken, isNull);

    await tester.tapText('Profil');
    expect(find.text('Piper Rantau'), findsOneWidget);
    expect(find.text('PR'), findsOneWidget);

    await tester.tapText('Keluar');
    await tester.tapText('Ya, Keluar');
    await tester.settleFrontend();
    expect(loggedOut, isTrue);
    expect(_mainApp, findsNothing);
    expect(find.text(_welcomeAction), findsOneWidget);
  });

  testWidgets('register, verify email, and continue to financial setup', (
    tester,
  ) async {
    final store = MemoryTokenStore();
    final calls = await launchFrontend(
      tester,
      store: store,
      handle: (request) => switch ((request.method, request.url.path)) {
        ('POST', '/api/v1/auth/register') => () {
          expect(jsonBody(request), {'email': 'baru@example.test'});
          return http.Response('', 202);
        }(),
        ('POST', '/api/v1/auth/resend-verification') => http.Response('', 202),
        ('POST', '/api/v1/auth/verify-email') => () {
          expect(jsonBody(request), {
            'email': 'baru@example.test',
            'code': '123456',
            'name': 'Mahasiswa Baru',
            'password': _password,
          });
          return http.Response('', 204);
        }(),
        ('POST', '/api/v1/auth/login') => payload(tokens('new')),
        ('GET', '/api/v1/finance/setup') => payload({
          'today': '2026-11-18',
          'setup': null,
        }),
        _ => null,
      },
    );

    await tester.tapText(_welcomeAction);
    expect(find.text('Buat Akunmu!'), findsOneWidget);
    await tester.enterKey('register-name', 'Mahasiswa Baru');
    await tester.enterKey('register-email', 'baru@example.test');
    await tester.enterKey('register-password', 'Pendek#1');
    await tester.enterKey('register-confirm', 'berbeda');
    await tester.tapKey('register-submit');
    expect(find.text('Kata sandi minimal 15 karakter.'), findsOneWidget);
    expect(find.text('Kata sandi belum sama.'), findsOneWidget);
    expect(
      find.text('Persetujuan diperlukan untuk melanjutkan.'),
      findsOneWidget,
    );
    expect(calls, isEmpty);

    await tester.enterKey('register-password', _password);
    await tester.enterKey('register-confirm', _password);
    await tester.tapKey('register-consent');
    await tester.tapKey('register-submit');
    expect(find.text('Periksa Emailmu'), findsOneWidget);

    await tester.tapText('Kirim ulang kode');
    expect(find.text('Kode baru telah dikirim.'), findsOneWidget);

    // A short code is caught before any request.
    await tester.enterKey('verification-code', '1234');
    await tester.tapKey('verification-submit');
    expect(find.text('Masukkan 6 digit kode dari email.'), findsOneWidget);
    expect(calls, hasLength(2));

    // A pasted "123 456" keeps only its six digits.
    await tester.enterKey('verification-code', '123 4567');
    await tester.tapKey('verification-submit');
    expect(find.text('Siapkan Keuanganmu'), findsOneWidget);
    // Masuk otomatis setelah verifikasi tidak mengingat sesi.
    expect(store.refreshToken, isNull);
    expect(calls, [
      'POST /api/v1/auth/register',
      'POST /api/v1/auth/resend-verification',
      'POST /api/v1/auth/verify-email',
      'POST /api/v1/auth/login',
      'GET /api/v1/finance/setup',
    ]);
  });

  testWidgets('forgot and reset password return to sign in', (tester) async {
    await launchFrontend(
      tester,
      store: MemoryTokenStore(),
      handle: (request) => switch ((request.method, request.url.path)) {
        ('POST', '/api/v1/auth/forgot-password') => () {
          expect(jsonBody(request), {'email': 'piper@example.test'});
          return http.Response('', 202);
        }(),
        ('POST', '/api/v1/auth/reset-password') => () {
          expect(jsonBody(request), {
            'email': 'piper@example.test',
            'code': '654321',
            'password': _password,
          });
          return http.Response('', 204);
        }(),
        _ => null,
      },
    );

    await tester.tapText('Masuk');
    await tester.tapText('Lupa Kata Sandi?');
    await tester.enterKey('forgot-email', 'piper@example.test');
    await tester.tapText('Kirim');
    expect(find.text('Periksa emailmu'), findsOneWidget);

    await tester.tapText('Saya Punya Kode');
    expect(find.textContaining('piper@example.test'), findsOneWidget);
    await tester.enterKey('reset-code', '654321');
    await tester.enterKey('reset-password', _password);
    await tester.enterKey('reset-confirm', _password);
    await tester.tapText('Simpan Kata Sandi');
    expect(find.text('Kata Sandi Diperbarui'), findsOneWidget);

    await tester.tapText('Kembali ke Login');
    expect(find.text(_signInTitle), findsOneWidget);
  });

  testWidgets('server errors are shown on the sign in form', (tester) async {
    await launchFrontend(
      tester,
      store: MemoryTokenStore(),
      handle: (request) => request.url.path == '/api/v1/auth/login'
          ? apiError(401, 'INVALID_CREDENTIALS', 'Kredensial tidak valid.')
          : null,
    );

    await tester.tapText('Masuk');
    await tester.enterKey('login-email', 'piper@example.test');
    await tester.enterKey('login-password', 'salah');
    await tester.tapKey('login-submit');
    expect(find.text('Kredensial tidak valid.'), findsOneWidget);
    expect(find.text(_signInTitle), findsOneWidget);
    expect(_mainApp, findsNothing);
  });

  testWidgets('bottom navigation switches between the main tabs', (
    tester,
  ) async {
    await launchFrontend(
      tester,
      store: MemoryTokenStore('refresh-stored'),
      handle: (request) => request.url.path == '/api/v1/auth/refresh'
          ? payload(tokens('rotated'))
          : signedInResponse(request),
    );

    expect(find.text('Siapkan keuanganmu dulu'), findsOneWidget);
    await tester.tapText('Transaksi');
    expect(find.text('Riwayat Transaksi'), findsOneWidget);
    await tester.tapText('Rencana');
    expect(find.text('Rencana & Pengingat'), findsOneWidget);
    await tester.tapText('Profil');
    expect(find.text('Profil Saya'), findsOneWidget);
    await tester.tapText('Beranda');
    expect(find.text('Siapkan keuanganmu dulu'), findsOneWidget);
  });
}

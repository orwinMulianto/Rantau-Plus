import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rantau_plus/app/auth_frontend_app.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/core/storage/secure_session_store.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary_api.dart';

final testBaseUrl = Uri.parse('http://127.0.0.1:8080');

http.Response payload(Map<String, Object?> data, [int status = 200]) =>
    http.Response(
      jsonEncode({'data': data}),
      status,
      headers: {'content-type': 'application/json'},
    );

http.Response apiError(int status, String code, String message) =>
    http.Response(
      jsonEncode({
        'error': {'code': code, 'message': message},
      }),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, Object?> tokens(String suffix) => {
  'access_token': 'access-$suffix',
  'refresh_token': 'refresh-$suffix',
};

Map<String, dynamic> jsonBody(http.Request request) =>
    jsonDecode(request.body) as Map<String, dynamic>;

const _emptyPage = <String, Object?>{
  'items': <Object>[],
  'total_pending': 0,
  'has_more': false,
};

/// Respons backend untuk akun yang sudah masuk dan sudah mengisi Financial
/// Setup. Mengembalikan null untuk permintaan lain.
http.Response? signedInResponse(http.Request request) =>
    switch ((request.method, request.url.path)) {
      ('GET', '/api/v1/finance/setup') => payload({
        'today': '2026-11-18',
        'setup': {
          'opening_balance': 2000000,
          'next_income_date': '2026-12-08',
          'reserve_amount': 0,
          'obligations': <Object>[],
        },
        'carry_over': <Object>[],
      }),
      ('GET', '/api/v1/auth/me') => payload({
        'name': 'Piper Rantau',
        'email': 'piper@example.test',
        'city': '',
        'timezone': 'Asia/Jakarta',
      }),
      ('GET', '/api/v1/finance/summary') => http.Response('', 204),
      ('GET', '/api/v1/finance/obligations' || '/api/v1/finance/transactions') =>
        payload(_emptyPage),
      ('GET', '/api/v1/reminders') => payload({
        'items': <Object>[],
        'next_cursor': null,
      }),
      _ => null,
    };

typedef RequestHandler =
    FutureOr<http.Response?> Function(http.Request request);

/// [RantauApi] yang sudah masuk dengan token `access-test`. Permintaan
/// setelah login diteruskan ke [handle].
Future<RantauApi> signedInApi(
  Future<http.Response> Function(http.Request request) handle,
) async {
  final client = MockClient((request) async {
    if (request.url.path == '/api/v1/auth/login') {
      return payload(tokens('test'));
    }
    return handle(request);
  });
  addTearDown(client.close);
  final api = RantauApi(client: client, baseUrl: testBaseUrl);
  await api.login('test@example.test', 'synthetic password');
  return api;
}

/// Menjalankan aplikasi utuh ([AuthFrontendApp]) dengan backend tiruan.
/// [handle] mengembalikan null untuk permintaan yang tidak diharapkan; tes
/// gagal jika ada permintaan seperti itu. Mengembalikan daftar permintaan.
Future<List<String>> launchFrontend(
  WidgetTester tester, {
  required SessionStore store,
  required RequestHandler handle,
}) async {
  tester.useTallScreen();
  final calls = <String>[];
  final unexpected = <String>[];
  final client = MockClient((request) async {
    final call = '${request.method} ${request.url.path}';
    calls.add(call);
    final response = await handle(request);
    if (response != null) return response;
    unexpected.add(call);
    return apiError(404, 'NOT_FOUND', 'Permintaan tidak diharapkan: $call');
  });
  addTearDown(client.close);
  // Kegagalan di dalam klien HTTP ditangkap aplikasi, jadi diperiksa di sini.
  addTearDown(() => expect(unexpected, isEmpty, reason: 'Permintaan tak terduga'));
  await tester.pumpWidget(
    AuthFrontendApp(
      api: RantauApi(client: client, baseUrl: testBaseUrl, sessionStore: store),
      summaryApi: FinanceSummaryApi(client: client, baseUrl: testBaseUrl),
    ),
  );
  await tester.settleFrontend();
  return calls;
}

extension AppTester on WidgetTester {
  void useTallScreen() {
    view.physicalSize = const Size(900, 1600);
    view.devicePixelRatio = 1;
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);
  }

  /// Menunggu animasi selesai, termasuk splash sambutan yang baru bergeser
  /// setelah timer 900 ms.
  Future<void> settleFrontend() async {
    await pumpAndSettle();
    await pump(const Duration(seconds: 1));
    await pumpAndSettle();
  }

  Future<void> tapText(String text) => tapOn(find.text(text));

  Future<void> tapKey(String key) => tapOn(find.byKey(Key(key)));

  Future<void> tapOn(Finder target) async {
    await ensureVisible(target);
    await tap(target);
    await pumpAndSettle();
  }

  Future<void> enterKey(String key, String value) async {
    final field = find.byKey(Key(key));
    await ensureVisible(field);
    await enterText(field, value);
    await pumpAndSettle();
  }
}

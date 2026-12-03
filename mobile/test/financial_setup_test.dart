import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rantau_plus/app/rantau_app.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary_api.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('Financial Setup requires a current preview before saving', (
    tester,
  ) async {
    tester.useTallScreen();
    Map<String, dynamic>? saved;
    var previews = 0;
    final client = MockClient((request) async {
      switch ((request.method, request.url.path)) {
        case ('POST', '/api/v1/auth/login'):
          return payload({
            'access_token': 'sample-access',
            'refresh_token': 'sample-refresh',
          });
        case ('GET', '/api/v1/finance/setup'):
          expect(request.headers['authorization'], 'Bearer sample-access');
          return payload({'today': '2026-11-18', 'setup': null});
        case ('POST', '/api/v1/finance/setup/preview'):
          expect(request.headers['authorization'], 'Bearer sample-access');
          previews++;
          return payload(
            _summary(jsonDecode(request.body) as Map<String, dynamic>),
          );
        case ('PUT', '/api/v1/finance/setup'):
          expect(request.headers['authorization'], 'Bearer sample-access');
          saved = jsonDecode(request.body) as Map<String, dynamic>;
          return payload(_summary(saved!));
        case ('GET', '/api/v1/finance/summary'):
          return saved == null
              ? http.Response('', 204)
              : payload(_summary(saved!));
        default:
          fail('Unexpected request ${request.method} ${request.url.path}');
      }
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      RantauApp(
        summaryApi: FinanceSummaryApi(client: client, baseUrl: testBaseUrl),
        api: RantauApi(client: client, baseUrl: testBaseUrl),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enter('Email', 'student@example.test');
    await tester.enter('Kata sandi', 'a long test password');
    await tester.tapOn(find.widgetWithText(FilledButton, 'Masuk'));

    await tester.tapText('Financial Setup');
    await tester.enter('Saldo awal', '2.000.000');
    await tester.tapText('Pilih tanggal');
    await tester.tapText('28');
    await tester.tapText('Pilih');
    await tester.enter('Dana cadangan', '200000');
    await tester.tapText('Tambah kewajiban');
    await tester.enter('Nama kewajiban', 'Kos');
    await tester.enter('Nominal kewajiban', '500000');
    expect(find.text('Simpan pengaturan'), findsNothing);
    expect(saved, isNull);

    await tester.tapText('Lihat pratinjau');
    expect(find.text('Rp1.300.000'), findsOneWidget);
    expect(find.text('Rp130.000/hari'), findsOneWidget);
    expect(saved, isNull);
    await tester.enter('Saldo awal', '2100000');
    expect(find.text('Simpan pengaturan'), findsNothing);

    await tester.tapText('Lihat pratinjau');
    await tester.tapText('Simpan pengaturan');
    expect(previews, 2);
    expect(saved, {
      'opening_balance': 2100000,
      'next_income_date': '2026-11-28',
      'reserve_amount': 200000,
      'obligations': [
        {'name': 'Kos', 'amount': 500000},
      ],
    });
    expect(find.text('Ringkasan keuangan'), findsOneWidget);
    expect(find.text('Rp140.000/hari'), findsOneWidget);
  });
}

Map<String, Object?> _summary(Map<String, dynamic> draft) {
  final obligations = draft['obligations'] as List<dynamic>;
  final unpaid = obligations.fold<int>(
    0,
    (total, item) => total + (item['amount'] as int),
  );
  final reserve = draft['reserve_amount'] as int;
  final available = (draft['opening_balance'] as int) - reserve - unpaid;
  return {
    'currency': 'IDR',
    'period': {
      'as_of_date': '2026-11-18',
      'next_income_date': draft['next_income_date'],
      'remaining_days': 10,
    },
    'available_funds': available,
    'safe_to_spend_daily': available ~/ 10,
    'runway_days': null,
    'average_daily_spending': 0,
    'projected_balance': available,
    'unpaid_obligations': unpaid,
    'reserve': reserve,
    'risk_status': 'BELUM_CUKUP_DATA',
  };
}

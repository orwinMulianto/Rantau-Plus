import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/app/rantau_app.dart';
import 'package:rantau_plus/core/auth/token_store.dart';
import 'package:rantau_plus/core/format/finance_format.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('Financial Setup saves only the latest previewed draft', (
    tester,
  ) async {
    Map<String, dynamic>? saved;
    var previews = 0;
    await launchFrontend(
      tester,
      store: MemoryTokenStore(),
      handle: (request) {
        if (request.url.path == '/api/v1/auth/login') {
          return payload(tokens('setup'));
        }
        expect(request.headers['authorization'], 'Bearer access-setup');
        switch ((request.method, request.url.path)) {
          case ('GET', '/api/v1/finance/setup'):
            return payload({'today': '2026-11-18', 'setup': null});
          case ('POST', '/api/v1/finance/setup/preview'):
            previews++;
            return payload(_summary(jsonBody(request)));
          case ('PUT', '/api/v1/finance/setup'):
            saved = jsonBody(request);
            return payload(_summary(saved!));
          case ('GET', '/api/v1/finance/summary'):
            return saved == null
                ? http.Response('', 204)
                : payload(_summary(saved!));
        }
        return signedInResponse(request);
      },
    );

    await tester.tapText('Masuk');
    await tester.enterKey('login-email', 'student@example.test');
    await tester.enterKey('login-password', 'a long test password');
    await tester.tapKey('login-submit');
    expect(find.text('Siapkan Keuanganmu'), findsOneWidget);

    await tester.tapKey('setup-next');
    await tester.enterKey('setup-opening', '2000000');
    await tester.tapKey('setup-next');
    expect(find.text('Atur Periode Keuangan'), findsOneWidget);
    await tester.tapText('14 hari');
    await tester.tapKey('setup-next');

    await tester.tapText('Tambah kewajiban');
    await tester.enterKey('obligation-name', 'Kos');
    await tester.enterKey('obligation-amount', '500000');
    await tester.tapKey('obligation-save');
    await tester.enterKey('setup-reserve', '200000');
    expect(find.text('Simpan & Mulai'), findsNothing);
    expect(previews, 0);

    await tester.tapKey('setup-next');
    expect(previews, 1);
    expect(find.text('Ringkasan Keuanganmu'), findsOneWidget);
    expect(find.text(formatRupiah(1300000)), findsOneWidget);
    expect(saved, isNull);

    // Mengubah alokasi membatalkan pratinjau, jadi tombol simpan hilang
    // sampai pratinjau baru dibuat.
    await tester.tapText('Ubah Alokasi');
    await tester.enterKey('setup-reserve', '100000');
    expect(find.text('Simpan & Mulai'), findsNothing);
    await tester.tapKey('setup-next');
    expect(previews, 2);
    expect(find.text(formatRupiah(1400000)), findsOneWidget);
    expect(saved, isNull);

    await tester.tapText('Simpan & Mulai');
    expect(saved, {
      'opening_balance': 2000000,
      'next_income_date': '2026-12-02',
      'reserve_amount': 100000,
      'obligations': [
        {'name': 'Kos', 'amount': 500000, 'due_date': '2026-12-02'},
      ],
    });
    expect(previews, 2);
    expect(find.byType(RantauApp), findsOneWidget);
    expect(find.text('Siapkan keuanganmu dulu'), findsNothing);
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
      'remaining_days': 14,
    },
    'available_funds': available,
    'safe_to_spend_daily': available ~/ 14,
    'runway_days': null,
    'average_daily_spending': 0,
    'projected_balance': available,
    'unpaid_obligations': unpaid,
    'reserve': reserve,
    'risk_status': 'BELUM_CUKUP_DATA',
  };
}

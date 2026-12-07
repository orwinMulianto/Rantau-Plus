import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rantau_plus/app/auth_frontend_app.dart';
import 'package:rantau_plus/app/rantau_app.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/dashboard/data/finance_summary_api.dart';
import 'package:rantau_plus/features/profile/data/http_account_repository.dart';

import 'test_helpers.dart';

void main() {
  testWidgets(
    'authenticated production root injects the HTTP profile adapter',
    (tester) async {
      tester.useTallScreen();
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/login') {
          return payload(tokens('wiring'));
        }
        expect(request.headers['authorization'], 'Bearer access-wiring');
        switch (request.url.path) {
          case '/api/v1/finance/setup':
            return payload({
              'today': '2027-01-01',
              'setup': {
                'opening_balance': 1000000,
                'next_income_date': '2027-01-15',
                'reserve_amount': 0,
                'obligations': <Object>[],
              },
              'carry_over': <Object>[],
            });
          case '/api/v1/auth/me':
            return payload({
              'name': 'Wiring',
              'email': 'wiring@example.test',
              'city': '',
              'timezone': 'Asia/Jakarta',
            });
          case '/api/v1/finance/summary':
            return http.Response('', 204);
          case '/api/v1/finance/obligations':
          case '/api/v1/finance/transactions':
            return payload({
              'items': <Object>[],
              'total_pending': 0,
              'has_more': false,
            });
          case '/api/v1/auth/profile':
            expect(request.method, 'PATCH');
            expect(jsonDecode(request.body), {
              'name': 'Saved through production',
            });
            return payload({
              'name': 'Saved through production',
              'email': 'wiring@example.test',
              'city': '',
              'timezone': 'Asia/Jakarta',
            });
          default:
            fail('Unexpected request: ${request.method} ${request.url.path}');
        }
      });
      addTearDown(client.close);
      final api = RantauApi(client: client, baseUrl: testBaseUrl);
      addTearDown(api.dispose);
      await api.login('wiring@example.test', 'synthetic password');
      await tester.pumpWidget(
        AuthFrontendApp(
          api: api,
          summaryApi: FinanceSummaryApi(client: client, baseUrl: testBaseUrl),
        ),
      );
      await tester.pumpAndSettle();
      final app = tester.widget<RantauApp>(find.byType(RantauApp));
      expect(app.accountRepository, isA<HttpAccountRepository>());
      final repository = app.accountRepository!;
      expect(repository.phoneEditable, isFalse);
      expect(repository.avatarEditable, isFalse);
      expect(repository.preferencesEditable, isFalse);
      final saved = await repository.save(name: 'Saved through production');
      expect(saved.name, 'Saved through production');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

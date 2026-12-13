import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/ai_companion/data/companion_api.dart';

void main() {
  Future<CompanionReply> ask(Map<String, Object?> financial) async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return http.Response(
          jsonEncode({
            'data': {'access_token': 'access-1', 'refresh_token': 'refresh-1'},
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'data': {
            'skill': 'finance',
            'mode': 'personal',
            'answer': 'Batas belanja hari ini Rp56.500.',
            'sources': [],
            'financial': financial,
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    final api = RantauApi(
      client: client,
      baseUrl: Uri.parse('http://127.0.0.1:8080'),
    );
    await api.login('ayu@example.test', 'password');
    return CompanionReply.ask(api, 'Berapa batas belanja hari ini?');
  }

  const base = {
    'available_funds': 1100000,
    'safe_to_spend_daily': 55000,
    'remaining_days': 20,
    'runway_days': null,
    'projected_balance': 100000,
  };

  test('summary reply shows today limit and remainder from the API', () async {
    final reply = await ask({
      ...base,
      'daily_limit': 56500,
      'spent_today': 30000,
      'remaining_today': -15000,
    });
    final labels = [for (final d in reply.details) d.label];
    expect(labels.take(3), [
      'Batas hari ini',
      'Sisa hari ini',
      'Safe-to-Spend',
    ]);
    // The thousands separator follows the active language.
    String digits(String value) => value.replaceAll(RegExp(r'[^0-9-]'), '');
    expect(digits(reply.details[0].value), '56500');
    expect(digits(reply.details[1].value), '-15000');
  });

  test(
    'summary reply from an older API keeps the Safe-to-Spend card',
    () async {
      final reply = await ask(base);
      final labels = [for (final d in reply.details) d.label];
      expect(labels.first, 'Safe-to-Spend');
      expect(labels, isNot(contains('Batas hari ini')));
    },
  );
}

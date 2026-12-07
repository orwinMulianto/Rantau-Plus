import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/profile/data/account_repository.dart';
import 'package:rantau_plus/features/profile/data/http_account_repository.dart';

void main() {
  const baseUrl = 'http://127.0.0.1:8080';
  final profile = {
    'name': 'Ayu',
    'email': 'ayu@example.test',
    'city': 'Bandung',
    'timezone': 'Asia/Jakarta',
  };

  test(
    'loads authenticated profile and patches only requested fields',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/login')) {
          return http.Response(
            jsonEncode({
              'data': {
                'access_token': 'access-1',
                'refresh_token': 'refresh-1',
              },
            }),
            200,
          );
        }
        if (request.method == 'GET') {
          return http.Response(jsonEncode({'data': profile}), 200);
        }
        return http.Response(
          jsonEncode({
            'data': {...profile, 'city': 'Surabaya'},
          }),
          200,
        );
      });
      addTearDown(client.close);
      final api = RantauApi(client: client, baseUrl: Uri.parse(baseUrl));
      await api.login('ayu@example.test', 'password');
      final repository = HttpAccountRepository(api);

      final loaded = await repository.load();
      expect(loaded.name, 'Ayu');
      expect(loaded.email, 'ayu@example.test');
      expect(loaded.city, 'Bandung');
      expect(loaded.timezone, 'Asia/Jakarta');
      expect(repository.editable, isTrue);
      expect(repository.phoneEditable, isFalse);
      expect(repository.avatarEditable, isFalse);
      expect(repository.preferencesEditable, isFalse);

      final saved = await repository.save(city: ' Surabaya ');
      expect(saved.city, 'Surabaya');
      expect(requests[1].url.path, '/api/v1/auth/me');
      expect(requests[1].headers['authorization'], 'Bearer access-1');
      expect(requests[2].method, 'PATCH');
      expect(requests[2].url.path, '/api/v1/auth/profile');
      expect(requests[2].headers['authorization'], 'Bearer access-1');
      expect(jsonDecode(requests[2].body), {'city': 'Surabaya'});
    },
  );

  test('rejects phone and empty patch without sending HTTP', () async {
    var profileCalls = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return http.Response(
          jsonEncode({
            'data': {'access_token': 'access', 'refresh_token': 'refresh'},
          }),
          200,
        );
      }
      profileCalls++;
      return http.Response(jsonEncode({'data': profile}), 200);
    });
    addTearDown(client.close);
    final api = RantauApi(client: client, baseUrl: Uri.parse(baseUrl));
    await api.login('ayu@example.test', 'password');
    final repository = HttpAccountRepository(api);
    await expectLater(
      repository.save(phone: '123'),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(repository.save(), throwsA(isA<ArgumentError>()));
    await expectLater(
      repository.setAvatar(true),
      throwsA(isA<AccountFeatureUnavailable>()),
    );
    await expectLater(
      repository.preferences(),
      throwsA(isA<AccountFeatureUnavailable>()),
    );
    await expectLater(
      repository.savePreferences(const AccountPreferences()),
      throwsA(isA<AccountFeatureUnavailable>()),
    );
    expect(profileCalls, 0);
  });

  test(
    'malformed profile fails safely and server errors are preserved',
    () async {
      var profileResponse = http.Response(
        jsonEncode({
          'data': {
            'name': '',
            'email': 'ayu@example.test',
            'city': '',
            'timezone': 'Asia/Jakarta',
          },
        }),
        200,
      );
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/login')) {
          return http.Response(
            jsonEncode({
              'data': {'access_token': 'access', 'refresh_token': 'refresh'},
            }),
            200,
          );
        }
        if (request.method == 'GET') return profileResponse;
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'RATE_LIMITED',
              'message': 'Terlalu banyak perubahan.',
            },
          }),
          429,
        );
      });
      addTearDown(client.close);
      final api = RantauApi(client: client, baseUrl: Uri.parse(baseUrl));
      await api.login('ayu@example.test', 'password');
      final repository = HttpAccountRepository(api);
      await expectLater(
        repository.load(),
        throwsA(
          isA<ApiFailure>().having((e) => e.statusCode, 'statusCode', 502),
        ),
      );
      profileResponse = http.Response(jsonEncode({'data': profile}), 200);
      await expectLater(
        repository.save(name: 'Ayu Baru'),
        throwsA(
          isA<ApiFailure>().having((e) => e.statusCode, 'statusCode', 429),
        ),
      );
    },
  );

  test('legacy AccountDetails defaults timezone to Jakarta', () {
    const details = AccountDetails(name: 'Ayu', email: 'ayu@example.test');
    expect(details.timezone, 'Asia/Jakarta');
  });
}

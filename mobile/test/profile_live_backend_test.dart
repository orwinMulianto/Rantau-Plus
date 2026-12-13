import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/profile/data/http_account_repository.dart';

void main() {
  final target = Platform.environment['PROFILE_FLUTTER_API_URL'];
  test(
    'actual Flutter profile adapter persists through Go and PostgreSQL',
    () async {
      final uri = Uri.parse(target!);
      expect(uri.scheme, 'http');
      expect(uri.host, '127.0.0.1');
      final client = http.Client();
      addTearDown(client.close);
      final api = RantauApi(client: client, baseUrl: uri);
      addTearDown(api.dispose);
      await api.login(
        Platform.environment['PROFILE_FLUTTER_EMAIL']!,
        Platform.environment['PROFILE_FLUTTER_PASSWORD']!,
      );
      final repository = HttpAccountRepository(api);
      final original = await repository.load();
      expect(original.name, 'Before Flutter');
      expect(original.city, '');
      expect(original.timezone, 'Asia/Jakarta');
      final updated = await repository.save(
        name: 'Flutter actual',
        city: 'Malang',
        timezone: 'Asia/Makassar',
      );
      expect(updated.name, 'Flutter actual');
      expect(updated.city, 'Malang');
      expect(updated.timezone, 'Asia/Makassar');
      final reloaded = await HttpAccountRepository(api).load();
      expect(reloaded.name, updated.name);
      expect(reloaded.city, updated.city);
      expect(reloaded.timezone, updated.timezone);
      await expectLater(
        repository.save(timezone: 'Mars/City'),
        throwsA(isA<ApiFailure>()),
      );
      final afterFailure = await repository.load();
      expect(afterFailure.timezone, 'Asia/Makassar');
      await api.logout();
      expect(api.signedIn, isFalse);
      await expectLater(repository.load(), throwsA(isA<ApiFailure>()));
    },
    skip: target == null
        ? 'Started only by the opt-in disposable Go/Postgres acceptance runner'
        : false,
  );
}

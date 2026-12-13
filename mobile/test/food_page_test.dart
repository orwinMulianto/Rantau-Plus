import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/core/theme/app_theme.dart';
import 'package:rantau_plus/features/food/data/food_api.dart';
import 'package:rantau_plus/features/food/data/food_location.dart';
import 'package:rantau_plus/features/food/presentation/food_page.dart';

import 'test_helpers.dart';

class _FixedLocation implements FoodLocationGateway {
  const _FixedLocation();
  @override
  Future<FoodCoordinates> request() async =>
      const FoodCoordinates(-7.27, 112.76);
  @override
  Future<void> openSettings({bool service = false}) async {}
}

const _keywordLabel = 'Cari makanan atau tempat';
const _notice = 'Kisaran harga tempat, bukan harga menu. Cek menu untuk memastikan.';

const _place = <String, Object?>{
  'name': 'Warung Murah',
  'address': 'Jl. Kampus 1',
  'maps_url': 'https://maps.google.com/?cid=1',
  'price_range': {
    'startPrice': {'currencyCode': 'IDR', 'units': '15000'},
  },
  'attributions': <Object>[],
};

Future<List<String>> _showFoodPage(
  WidgetTester tester,
  Future<http.Response> Function(http.Request request) handle,
) async {
  tester.useTallScreen();
  final calls = <String>[];
  final api = await signedInApi((request) {
    calls.add('${request.method} ${request.url.path}');
    return handle(request);
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      // Di aplikasi, Scaffold disediakan oleh FinanceWorkspace.
      home: Scaffold(
        body: FoodPage(
          api: FoodApi(api),
          onOpen: (_) {},
          locationGateway: const _FixedLocation(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}

/// Field yang masih kosong, dicari dari teks petunjuknya.
Future<void> _enterByHint(WidgetTester tester, String hint, String value) =>
    tester.enterText(find.widgetWithText(TextField, hint), value);

void main() {
  testWidgets('device location searches the food endpoint without chat', (
    tester,
  ) async {
    final calls = await _showFoodPage(tester, (request) async {
      if (request.url.path == '/api/v1/food/recommendations') {
        expect(request.url.queryParameters['budget'], '25000');
        return payload({
          'items': [
            {..._place, 'budget_status': 'potential_match'},
          ],
          'query': {
            'latitude': -7.27,
            'longitude': 112.76,
            'radius_m': 2000,
            'budget': 25000,
          },
          'source': {'id': 'google_maps', 'title': 'Google Maps'},
          'notice': _notice,
        });
      }
      return apiError(404, 'NOT_FOUND', 'Tidak diharapkan');
    });

    await tester.tapText('Izinkan Lokasi');
    // Endpoint lokasi tidak menerima kata kunci.
    expect(find.text(_keywordLabel), findsNothing);
    expect(find.textContaining('tidak memakai kuota chat'), findsOneWidget);

    await _enterByHint(tester, 'Masukkan anggaran', '25000');
    await tester.tapText('Cari');

    expect(calls, ['GET /api/v1/food/recommendations']);
    expect(find.text('Warung Murah'), findsOneWidget);
    expect(find.text(_notice), findsOneWidget);
  });

  testWidgets('manual area still searches through the companion chat', (
    tester,
  ) async {
    final calls = await _showFoodPage(tester, (request) async {
      if (request.url.path == '/api/v1/assistant/chat') {
        final message = (jsonDecode(request.body) as Map)['message'] as String;
        expect(message, contains('nasi'));
        expect(message, contains('Kampus B UNAIR'));
        return payload({
          'mode': 'places',
          'answer': '',
          'places': [_place],
        });
      }
      return apiError(404, 'NOT_FOUND', 'Tidak diharapkan');
    });

    await tester.tapText('Pilih area secara manual');
    expect(find.text(_keywordLabel), findsOneWidget);
    expect(find.textContaining('kuota chat'), findsOneWidget);
    expect(find.textContaining('tidak memakai kuota chat'), findsNothing);

    await _enterByHint(tester, 'Nasi, warung, ayam geprek…', 'nasi');
    await _enterByHint(tester, 'Masukkan anggaran', '25000');
    await _enterByHint(tester, 'Contoh: Kampus B UNAIR, Surabaya', 'Kampus B UNAIR');
    await tester.pumpAndSettle();
    await tester.tapText('Cari');

    expect(calls, ['POST /api/v1/assistant/chat']);
    expect(find.text('Warung Murah'), findsOneWidget);
  });
}

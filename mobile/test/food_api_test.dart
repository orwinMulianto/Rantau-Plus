import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/core/network/rantau_api.dart';
import 'package:rantau_plus/features/food/data/food_api.dart';

import 'test_helpers.dart';

const _notice = 'Kisaran harga tempat, bukan harga menu. Cek menu untuk memastikan.';

Map<String, Object?> recommendations(List<Map<String, Object?>> items) => {
  'items': items,
  'query': {
    'latitude': -7.27,
    'longitude': 112.76,
    'radius_m': 2000,
    'budget': 25000,
  },
  'source': {'id': 'google_maps', 'title': 'Google Maps'},
  'notice': _notice,
};

const warungMurah = <String, Object?>{
  'name': 'Warung Murah',
  'address': 'Jl. Kampus 1',
  'maps_url': 'https://maps.google.com/?cid=1',
  'open_now': true,
  'price_level': 'PRICE_LEVEL_INEXPENSIVE',
  'price_range': {
    'startPrice': {'currencyCode': 'IDR', 'units': '15000'},
  },
  'attributions': [
    {'provider': 'Penulis Ulasan', 'providerUri': 'https://example.test/a'},
  ],
  'budget_status': 'potential_match',
};

const kedaiTanpaHarga = <String, Object?>{
  'name': 'Kedai Tanpa Harga',
  'address': null,
  'maps_url': 'https://maps.google.com/?cid=2',
  'open_now': null,
  'price_level': null,
  'price_range': null,
  'attributions': <Object>[],
  'budget_status': 'unknown',
};

void main() {
  test('nearby calls the food endpoint with coordinates and budget', () async {
    http.Request? sent;
    final api = await signedInApi((request) async {
      sent = request;
      return payload(recommendations([warungMurah, kedaiTanpaHarga]));
    });

    final result = await FoodApi(api).nearby(
      location: const FoodCoordinates(-7.27, 112.76),
      budget: 25000,
    );

    expect(sent!.method, 'GET');
    expect(sent!.url.path, '/api/v1/food/recommendations');
    expect(sent!.url.queryParameters, {
      'lat': '-7.27',
      'lng': '112.76',
      'radius': '2000',
      'budget': '25000',
    });
    expect(sent!.headers['authorization'], 'Bearer access-test');
    expect(result.notice, _notice);
    expect(result.places.map((p) => p.name), [
      'Warung Murah',
      'Kedai Tanpa Harga',
    ]);

    final first = result.places.first;
    expect(first.address, 'Jl. Kampus 1');
    expect(first.openNow, isTrue);
    expect(first.priceLabel, 'Mulai Rp15.000');
    expect(first.budgetStatus, 'potential_match');
    expect(first.attributions.single.provider, 'Penulis Ulasan');

    final second = result.places.last;
    expect(second.address, '');
    expect(second.openNow, isNull);
    expect(second.priceLabel, 'Harga belum tersedia');
    expect(second.budgetStatus, 'unknown');
  });

  test('nearby reports the server rate limit message', () async {
    final api = await signedInApi(
      (_) async => apiError(
        429,
        'RATE_LIMITED',
        'Terlalu banyak pencarian. Coba lagi nanti.',
      ),
    );

    await expectLater(
      FoodApi(api).nearby(
        location: const FoodCoordinates(-7.27, 112.76),
        budget: 25000,
      ),
      throwsA(
        isA<ApiFailure>()
            .having((e) => e.statusCode, 'statusCode', 429)
            .having((e) => e.code, 'code', 'RATE_LIMITED')
            .having(
              (e) => e.message,
              'message',
              'Terlalu banyak pencarian. Coba lagi nanti.',
            ),
      ),
    );
  });
}

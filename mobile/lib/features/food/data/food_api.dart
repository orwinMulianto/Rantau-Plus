import '../../../core/format/finance_format.dart';
import '../../../core/network/rantau_api.dart';

class FoodCoordinates {
  const FoodCoordinates(this.latitude, this.longitude);
  final double latitude, longitude;
  Map<String, Object> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
  };
}

class PlaceAttribution {
  const PlaceAttribution(this.provider, this.uri);
  final String provider;
  final Uri? uri;
}

class FoodPlace {
  const FoodPlace({
    required this.name,
    required this.address,
    required this.mapsUrl,
    required this.priceLabel,
    required this.attributions,
    this.openNow,
    this.minimumIdr,
    this.budgetStatus,
  });
  factory FoodPlace.fromJson(Map<String, dynamic> json) {
    final range = json['price_range'] as Map<String, dynamic>?;
    final start = range?['startPrice'] as Map<String, dynamic>?;
    final end = range?['endPrice'] as Map<String, dynamic>?;
    int? units(Map<String, dynamic>? value) =>
        value == null ? null : int.tryParse('${value['units'] ?? ''}');
    String? money(Map<String, dynamic>? value) {
      final amount = units(value);
      if (amount == null || value == null) return null;
      return value['currencyCode'] == 'IDR'
          ? formatRupiah(amount)
          : '${value['currencyCode']} $amount';
    }

    final low = money(start), high = money(end);
    final attributions = <PlaceAttribution>[];
    for (final value in json['attributions'] as List? ?? []) {
      if (value case {'provider': final String provider}) {
        attributions.add(
          PlaceAttribution(
            provider,
            Uri.tryParse(value['providerUri'] as String? ?? ''),
          ),
        );
      }
    }
    return FoodPlace(
      name: json['name'] as String,
      address: json['address'] as String? ?? '',
      mapsUrl: Uri.tryParse(json['maps_url'] as String? ?? ''),
      openNow: json['open_now'] as bool?,
      priceLabel: low == null
          ? 'Harga belum tersedia'
          : high == null
          ? 'Mulai $low'
          : '$low–$high',
      minimumIdr: start?['currencyCode'] == 'IDR' ? units(start) : null,
      attributions: attributions,
      budgetStatus: json['budget_status'] as String?,
    );
  }
  final String name, address, priceLabel;
  final Uri? mapsUrl;
  final bool? openNow;
  final int? minimumIdr;
  final List<PlaceAttribution> attributions;

  /// `potential_match`, `unknown`, or `not_filtered` from
  /// `GET /api/v1/food/recommendations`; null for chat results.
  final String? budgetStatus;
}

class FoodResults {
  const FoodResults(this.places, {this.notice});
  final List<FoodPlace> places;

  /// Server note about the prices, shown above the results.
  final String? notice;
}

class FoodApi {
  const FoodApi(this.api);
  final RantauApi api;

  /// Nearest places from Google Places through Go. Does not use the chat quota.
  /// The server filters by [budget] and accepts no keyword or area text.
  Future<FoodResults> nearby({
    required FoodCoordinates location,
    required int budget,
    int radiusMeters = 2000,
  }) async {
    final path = Uri(
      path: '/api/v1/food/recommendations',
      queryParameters: {
        'lat': '${location.latitude}',
        'lng': '${location.longitude}',
        'radius': '$radiusMeters',
        'budget': '$budget',
      },
    ).toString();
    final data = RantauApi.data(
      await api.request('GET', path, private: true),
    );
    return FoodResults(
      (data['items'] as List? ?? [])
          .map((e) => FoodPlace.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      notice: data['notice'] as String?,
    );
  }

  /// Searches a typed area through the Companion chat, because the food
  /// endpoint accepts coordinates only. This consumes the account's chat quota.
  Future<List<FoodPlace>> search({
    required String query,
    required int budget,
    required String area,
    FoodCoordinates? location,
  }) async {
    final message =
        'Cari tempat makan ${query.trim()} '
        '${location == null ? 'di area ${area.trim()}' : 'di sekitar lokasi saya'}. '
        'Anggaran maksimal Rp$budget. Tampilkan pilihan tempat makan dari Google Maps.';
    final data = RantauApi.data(
      await api.request(
        'POST',
        '/api/v1/assistant/chat',
        private: true,
        body: {
          'message': message,
          if (location != null) 'location': location.toJson(),
        },
      ),
    );
    if (data['mode'] != 'places') {
      throw ApiFailure(
        data['answer'] as String? ?? 'Pencarian tempat makan belum tersedia.',
        503,
        code: 'FOOD_UNAVAILABLE',
      );
    }
    return (data['places'] as List? ?? [])
        .map((e) => FoodPlace.fromJson(e as Map<String, dynamic>))
        .where((e) => e.minimumIdr == null || e.minimumIdr! <= budget)
        .toList(growable: false);
  }
}

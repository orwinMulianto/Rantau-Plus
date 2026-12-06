import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/food_api.dart';

bool isGoogleMapsUrl(Uri? uri) {
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
    return false;
  }
  return const {
    'www.google.com',
    'maps.google.com',
    'google.com',
    'maps.app.goo.gl',
    'goo.gl',
    'www.google.co.id',
    'maps.google.co.id',
  }.contains(uri.host.toLowerCase());
}

Future<void> openFoodLink(
  BuildContext context,
  Uri? uri, {
  bool mapsOnly = false,
}) async {
  if (uri == null ||
      !const {'https', 'http'}.contains(uri.scheme) ||
      (mapsOnly && !isGoogleMapsUrl(uri))) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr("Tautan tempat belum tersedia."))),
    );
    return;
  }
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr("Tautan belum dapat dibuka. Coba lagi."))),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr("Tautan belum dapat dibuka. Coba lagi."))),
      );
    }
  }
}

class FoodAttributions extends StatelessWidget {
  const FoodAttributions({super.key, required this.places});
  final List<FoodPlace> places;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final providers = <String, PlaceAttribution>{};
    for (final place in places) {
      for (final attribution in place.attributions) {
        providers['${attribution.provider}|${attribution.uri}'] = attribution;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: () =>
              openFoodLink(context, Uri.parse('https://maps.google.com/')),
          child: Text(
            tr("Sumber: Google Maps"),
            style: TextStyle(fontSize: 12),
          ),
        ),
        for (final attribution in providers.values)
          TextButton(
            onPressed: attribution.uri == null
                ? null
                : () => openFoodLink(context, attribution.uri),
            child: Text(
              attribution.provider,
              style: const TextStyle(fontSize: 11),
            ),
          ),
      ],
    );
  }
}

class FoodDetailPage extends StatelessWidget {
  const FoodDetailPage({super.key, required this.place});
  final FoodPlace place;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return FinancePage(
      children: [
        FinanceHeader(
          tr("Detail Tempat Makan"),
          tr("Informasi dari Google Maps dapat berubah."),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.asset(
            'assets/finance/restaurant_illustration.png',
            height: 183,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            cacheWidth: 1000,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr("Ilustrasi desain · bukan foto tempat ini"),
          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 28),
        Text(place.name, style: financeHeading(context)),
        const SizedBox(height: 8),
        if (place.address.isNotEmpty)
          Text(
            place.address,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        if (place.openNow != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              place.openNow! ? tr("Sedang buka") : tr("Sedang tutup"),
              style: TextStyle(
                fontSize: 12,
                color: place.openNow!
                    ? const Color(0xFF00815F)
                    : FinanceColors.red,
              ),
            ),
          ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.lightBlue),
          ),
          child: Row(
            children: [
              const FinanceIcon('wallet'),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr("Kisaran Harga"),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      place.priceLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          tr(
            "Kisaran harga dari penyedia bukan harga per porsi. Periksa harga langsung di tempat. Data menu dan jarak belum tersedia.",
          ),
          style: TextStyle(
            fontSize: 12,
            height: 1.6,
            color: AppColors.textSecondary,
          ),
        ),
        FoodAttributions(places: [place]),
        const SizedBox(height: 24),
        FinanceAction(
          label: tr("Buka Rute di Maps"),
          onPressed: isGoogleMapsUrl(place.mapsUrl)
              ? () => openFoodLink(context, place.mapsUrl, mapsOnly: true)
              : null,
        ),
      ],
    );
  }
}

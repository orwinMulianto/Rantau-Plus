import 'finance_dates.dart';
import '../localization/app_language.dart';

String formatRupiah(int amount) {
  final digits = amount.toString().replaceFirst('-', '');
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => AppLanguage.instance.locale.languageCode == 'en' ? ',' : '.',
  );
  return '${amount < 0 ? '-' : ''}Rp$grouped';
}

String displayDate(String date) =>
    AppLanguage.instance.locale.languageCode == 'en'
    ? financeDate(date)
    : date.split('-').reversed.join('/');

String dateKey(DateTime date) => date.toIso8601String().split('T').first;

String formatDecimal(num value, {int decimals = 2}) => value
    .toStringAsFixed(decimals)
    .replaceAll(
      '.',
      AppLanguage.instance.locale.languageCode == 'en' ? '.' : ',',
    );

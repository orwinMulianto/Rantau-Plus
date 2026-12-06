import '../localization/app_language.dart';

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _englishMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
List<String> get _localizedMonths =>
    AppLanguage.instance.locale.languageCode == 'en' ? _englishMonths : _months;

String financeDate(String value, {bool short = false}) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  final month = _localizedMonths[date.month - 1];
  return short
      ? '${date.day} ${month.substring(0, 3)}'
      : '${date.day} $month ${date.year}';
}

String financeMonth(String value) {
  final date = DateTime.tryParse(value);
  return date == null
      ? value
      : '${_localizedMonths[date.month - 1]} ${date.year}';
}

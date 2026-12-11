import '../../../l10n/app_strings.dart';
import '../../../core/format/finance_format.dart';
import '../../transactions/data/transactions_api.dart';
import '../../../core/network/rantau_api.dart';

class CompanionReply {
  const CompanionReply({
    required this.mode,
    required this.message,
    required List<({String label, String value})> details,
    this.detailsBuilder,
    required this.actions,
    required this.sources,
    this.title,
    this.suggestions = const [],
    this.transactions = const [],
    this.showDaily = false,
  }) : _details = details;

  final String? title;
  final List<String> suggestions;
  final List<FinanceTransaction> transactions;
  final bool showDaily;
  final String mode;
  final String message;
  final List<({String label, String value})> _details;
  final List<({String label, String value})> Function()? detailsBuilder;
  List<({String label, String value})> get details =>
      detailsBuilder?.call() ?? _details;
  final List<String> actions;
  final List<String> sources;

  static Future<CompanionReply> ask(RantauApi api, String message) async {
    final response = await api.request(
      'POST',
      '/api/v1/assistant/chat',
      private: true,
      body: {'message': message},
    );
    final data = RantauApi.data(response);
    List<({String label, String value})> buildDetails() {
      final details = <({String label, String value})>[];
      if (data['financial'] case {
        'available_funds': final int available,
        'safe_to_spend_daily': final int dailyLimit,
        'remaining_days': final int days,
        'runway_days': final num? runway,
        'projected_balance': final int projected,
      }) {
        // Today's locked limit matches the Dashboard; older APIs omit it.
        if (data['financial'] case {
          'daily_limit': final int todayLimit,
          'remaining_today': final int remainingToday,
        }) {
          details.addAll([
            (label: 'Batas hari ini', value: formatRupiah(todayLimit)),
            (label: 'Sisa hari ini', value: formatRupiah(remainingToday)),
          ]);
        }
        details.addAll([
          (
            label: 'Safe-to-Spend',
            value: tr('{p0}/hari', [formatRupiah(dailyLimit)]),
          ),
          (label: 'Dana tersedia', value: formatRupiah(available)),
          (
            label: 'Sisa waktu hingga pemasukan',
            value: tr('{p0} hari', [days]),
          ),
          if (runway != null && runway > 0)
            (
              label: 'Financial Runway',
              value: tr('{p0} hari', [formatDecimal(runway, decimals: 1)]),
            ),
          (label: 'Proyeksi saldo', value: formatRupiah(projected)),
        ]);
      }
      if (data['simulation'] case {
        'amount': final int amount,
        'available_after': final int available,
        'daily_limit_after': final int dailyLimit,
        'projected_after': final int projected,
      }) {
        details.addAll([
          (label: 'Nominal simulasi', value: formatRupiah(amount)),
          (
            label: 'Dana tersedia setelah belanja',
            value: formatRupiah(available),
          ),
          (
            label: 'Batas harian baru',
            value: tr('{p0}/hari', [formatRupiah(dailyLimit)]),
          ),
          (
            label: 'Proyeksi saldo setelah belanja',
            value: formatRupiah(projected),
          ),
        ]);
      }
      return details;
    }

    return CompanionReply(
      title: data['title'] as String?,
      suggestions:
          (data['suggestions'] as List?)?.whereType<String>().toList() ?? [],
      transactions: [
        for (final item in data['transactions'] as List? ?? [])
          FinanceTransaction.fromJson(item as Map<String, dynamic>),
      ],
      showDaily: data['financial'] != null || data['mode'] == 'simulation',
      mode: data['mode'] as String,
      message: data['answer'] as String,
      details: const [],
      detailsBuilder: buildDetails,
      actions: (data['actions'] as List?)?.whereType<String>().toList() ?? [],
      sources: [
        for (final source in data['sources'] as List? ?? [])
          if (source case {'title': final String title}) title,
      ],
    );
  }
}

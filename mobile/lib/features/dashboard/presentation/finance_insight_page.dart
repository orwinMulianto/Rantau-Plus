import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../../core/widgets/finance_list_page.dart';
import '../../financial_setup/data/financial_setup_api.dart';
import '../../transactions/data/transactions_api.dart';
import '../../transactions/presentation/transaction_row.dart';
import '../data/finance_summary.dart';
import 'insight_widgets.dart';

/// Ringkasan selalu berasal dari Go; riwayat hanya untuk rincian dan grafik.
class FinanceInsightPage extends StatefulWidget {
  const FinanceInsightPage({
    super.key,
    required this.api,
    required this.summary,
    required this.kind,
    required this.onSimulation,
    required this.onTransaction,
  });
  final RantauApi api;
  final FinanceSummary summary;
  final String kind;
  final VoidCallback onSimulation;
  final ValueChanged<FinanceTransaction> onTransaction;
  @override
  State<FinanceInsightPage> createState() => _FinanceInsightPageState();
}

class _FinanceInsightPageState extends State<FinanceInsightPage> {
  late FinanceSummary _summary = widget.summary;
  List<FinanceTransaction> _items = [];
  bool _busy = true;
  String? _error;
  int _version = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final version = ++_version;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Fetch all pages so today's entries cannot silently disappear after page 1.
      // Stop after the display window because the API sorts date DESC.
      final summary = await FinancialSetupApi(widget.api).summary();
      if (summary == null) {
        throw ApiFailure(tr("Atur periode keuangan terlebih dahulu."), 409);
      }
      final since = widget.kind == 'daily'
          ? summary.asOfDate
          : dateKey(
              DateTime.parse(
                summary.asOfDate,
              ).subtract(const Duration(days: 6)),
            );
      final rows = <FinanceTransaction>[];
      var page = 1;
      while (true) {
        final data = await TransactionsApi(
          widget.api,
        ).list(type: 'EXPENSE', page: page);
        if (!mounted || version != _version) return;
        rows.addAll(
          data.items.where(
            (e) =>
                e.date.compareTo(since) >= 0 &&
                e.date.compareTo(summary.asOfDate) <= 0 &&
                (widget.kind != 'daily' || !e.obligationPayment),
          ),
        );
        if (!data.hasMore ||
            data.items.isEmpty ||
            data.items.last.date.compareTo(since) < 0) {
          break;
        }
        if (data.page != page) {
          throw ApiFailure(tr("Halaman riwayat tidak valid. Coba lagi."), 502);
        }
        page++;
      }
      if (!mounted || version != _version) return;
      setState(() {
        _summary = summary;
        _items = rows;
      });
    } catch (e) {
      if (mounted && version == _version) {
        setState(() => _error = authErrorMessage(e));
      }
    } finally {
      if (mounted && version == _version) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final s = _summary;
    final daily = widget.kind == 'daily';
    final remaining = s.remainingToday;
    final spent = s.spentToday;
    final limit = s.dailyLimit;
    final runway = s.runwayDays;
    final risk = switch (s.riskStatus) {
      'AMAN' => tr("Aman"),
      'BERISIKO' => tr("Berisiko"),
      _ => tr("Waspada"),
    };
    final statusColor = switch (s.riskStatus) {
      'AMAN' => FinanceColors.mintPanel,
      'BERISIKO' => FinanceColors.redPanel,
      _ => FinanceColors.yellowPanel,
    };
    return FinanceListPage(
      onRefresh: _load,
      itemCount: daily && !_busy && _error == null ? _items.length : 0,
      itemBuilder: (_, index) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TransactionRow(
          key: ValueKey('daily-${_items[index].id}'),
          item: _items[index],
          onTap: () => widget.onTransaction(_items[index]),
        ),
      ),
      header: [
        FinanceHeader(
          daily ? 'Safe-to-Spend' : 'Financial Runway',
          daily
              ? tr("Perkiraan aman untuk hari ini.")
              : tr("Estimasi ketahanan dana berdasarkan transaksi."),
        ),
        InsightPanel(
          border: false,
          color: daily && remaining != null && remaining < 0
              ? FinanceColors.redPanel
              : FinanceColors.mintPanel,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                daily ? tr("Sisa Aman Hari Ini") : tr("Runway Saat Ini"),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              Text(
                daily
                    ? (remaining == null
                          ? tr("Belum tersedia")
                          : formatRupiah(remaining))
                    : insightDays(runway),
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 20),
              if (daily)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 160,
                      child: Text(
                        spent == null || limit == null
                            ? tr("Rincian harian belum tersedia dari server.")
                            : tr("{p0} telah digunakan dari {p1}", [
                                formatRupiah(spent),
                                formatRupiah(limit),
                              ]),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        tr("{p0} hari tersisa", [s.remainingDays]),
                        style: const TextStyle(
                          fontSize: 12,
                          color: FinanceColors.red,
                        ),
                      ),
                    ),
                  ],
                )
              else
                Text(
                  tr("{p0} ÷ {p1} per hari", [
                    formatRupiah(s.availableFunds),
                    formatRupiah(s.averageDailySpending),
                  ]),
                  style: const TextStyle(fontSize: 12),
                ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        InsightMetrics(
          firstLabel: daily ? tr("Terpakai hari ini") : 'Target',
          firstValue: daily
              ? (spent == null ? '—' : formatRupiah(spent))
              : insightDays(s.remainingDays),
          secondLabel: daily ? tr("Sisa harian") : tr("Selisih"),
          secondValue: daily
              ? (remaining == null
                    ? '—'
                    : formatRupiah(remaining < 0 ? 0 : remaining))
              : insightDays(runway == null ? null : runway - s.remainingDays),
        ),
        if (!daily) ...[
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr("Status {p0}", [risk]),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  runway == null
                      ? tr(
                          "Catat pengeluaran untuk memperoleh estimasi ketahanan dana.",
                        )
                      : s.riskStatus == 'AMAN'
                      ? tr(
                          "Pola belanja saat ini diperkirakan cukup sampai pemasukan berikutnya.",
                        )
                      : tr(
                          "Pola belanja saat ini berpotensi membuat dana habis sebelum target.",
                        ),
                  style: const TextStyle(fontSize: 12, height: 1.6),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 32),
        Text(
          daily ? tr("Rincian Hari Ini") : tr("Grafik Pengeluaran"),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 14),
        if (_busy)
          const Center(child: CircularProgressIndicator())
        else if (_error != null)
          FinanceError(_error!, onRetry: _load)
        else if (daily) ...[
          if (_items.isEmpty)
            Text(
              tr("Belum ada pengeluaran hari ini."),
              style: TextStyle(fontSize: 12),
            ),
        ] else
          _SpendingChart(items: _items, asOfDate: s.asOfDate),
        if (!daily) ...[
          const SizedBox(height: 32),
          FinanceAction(label: tr("Simulasi"), onPressed: widget.onSimulation),
        ],
      ],
    );
  }
}

class _SpendingChart extends StatelessWidget {
  const _SpendingChart({required this.items, required this.asOfDate});
  final List<FinanceTransaction> items;
  final String asOfDate;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final end = DateTime.parse(asOfDate);
    final totals = <String, int>{
      for (var i = 6; i >= 0; i--) dateKey(end.subtract(Duration(days: i))): 0,
    };
    for (final t in items) {
      if (totals.containsKey(t.date)) {
        totals[t.date] = totals[t.date]! + t.amount;
      }
    }
    final maximum = totals.values.fold<int>(0, (a, b) => a > b ? a : b);
    return InsightPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr("7 hari terakhir · pengeluaran tercatat"),
            style: TextStyle(fontSize: 11),
          ),
          const SizedBox(height: 16),
          if (maximum == 0)
            SizedBox(
              height: 120,
              child: Center(child: Text(tr("Belum ada data pengeluaran."))),
            )
          else
            for (final entry in totals.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  label:
                      '${financeDate(entry.key, short: true)}: ${formatRupiah(entry.value)}',
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(
                          financeDate(entry.key, short: true),
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: entry.value / maximum,
                            minHeight: 10,
                            color: FinanceColors.cyanPanel,
                            backgroundColor: const Color(0xFFF1F5F6),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatRupiah(entry.value),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
          Text(
            tr(
              "Termasuk transaksi pelunasan tagihan; berbeda dari perhitungan belanja harian.",
            ),
            style: TextStyle(fontSize: 10, height: 1.5),
          ),
        ],
      ),
    );
  }
}

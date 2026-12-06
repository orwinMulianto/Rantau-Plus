import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/finance_summary.dart';

class FinanceInsightSheet extends StatefulWidget {
  const FinanceInsightSheet({
    super.key,
    required this.api,
    required this.summary,
    required this.kind,
  });
  final RantauApi api;
  final FinanceSummary summary;
  final String kind;
  @override
  State<FinanceInsightSheet> createState() => _FinanceInsightSheetState();
}

class _FinanceInsightSheetState extends State<FinanceInsightSheet> {
  final _form = GlobalKey<FormState>();
  final _spending = TextEditingController();
  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _result;
  @override
  void dispose() {
    _spending.dispose();
    super.dispose();
  }

  Future<void> _simulate() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final result = RantauApi.data(
        await widget.api.request(
          'POST',
          '/api/v1/finance/simulations/daily-spending',
          private: true,
          body: {'daily_spending': int.parse(_spending.text)},
        ),
      );
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final summary = widget.summary;
    final title = switch (widget.kind) {
      'daily' => tr("Batas Harian"),
      'runway' => 'Runway',
      _ => tr("Simulasi Hemat"),
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          32 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: financeHeading(context)),
              const SizedBox(height: 16),
              if (widget.kind == 'daily') ...[
                Text(
                  tr("Batas hari ini: {p0}", [
                    formatRupiah(
                      summary.dailyLimit ?? summary.safeToSpendDaily,
                    ),
                  ]),
                ),
                if (summary.spentToday != null)
                  Text(
                    tr("Telah digunakan: {p0}", [
                      formatRupiah(summary.spentToday!),
                    ]),
                  ),
                if (summary.remainingToday != null)
                  Text(
                    tr("Sisa hari ini: {p0}", [
                      formatRupiah(summary.remainingToday!),
                    ]),
                  ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    "Angka dihitung oleh sistem. Pelunasan tagihan tidak dihitung dua kali dalam belanja harian.",
                  ),
                ),
              ] else ...[
                Text(
                  summary.runwayDays == null
                      ? tr("Belum cukup riwayat pengeluaran.")
                      : tr("Dana diperkirakan cukup {p0} hari.", [
                          formatDecimal(summary.runwayDays!),
                        ]),
                ),
                Text(
                  tr("Pemasukan berikutnya {p0} hari lagi.", [
                    summary.remainingDays,
                  ]),
                ),
                if (widget.kind == 'simulation') ...[
                  const SizedBox(height: 24),
                  RantauLabeledField(
                    label: tr("Rencana belanja per hari"),
                    controller: _spending,
                    prefixText: 'Rp ',
                    enabled: !_busy,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                      LengthLimitingTextInputFormatter(15),
                    ],
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                        ? 'Masukkan nominal lebih dari 0.'
                        : null,
                    onChanged: (_) {
                      if (_result != null) setState(() => _result = null);
                    },
                  ),
                  const SizedBox(height: 24),
                  FinanceAction(
                    label: tr("Lihat Simulasi"),
                    onPressed: _simulate,
                    busy: _busy,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    FinanceError(_error!),
                  ],
                  if (_result != null) ...[
                    const SizedBox(height: 20),
                    RantauNotice(
                      tr("Runway simulasi: {p0} hari. {p1}", [
                        formatDecimal(_result!['simulated_runway_days'] as num),
                        _result!['enough_until_next_income'] == true
                            ? tr(
                                "Diperkirakan cukup sampai pemasukan berikutnya.",
                              )
                            : tr("Belum cukup sampai pemasukan berikutnya."),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    Text(tr("Simulasi tidak menyimpan transaksi.")),
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

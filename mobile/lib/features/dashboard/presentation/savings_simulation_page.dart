import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/network/rantau_api.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/finance_summary.dart';
import 'insight_widgets.dart';

class SavingsSimulationPage extends StatefulWidget {
  const SavingsSimulationPage({
    super.key,
    required this.api,
    required this.summary,
  });
  final RantauApi api;
  final FinanceSummary summary;
  @override
  State<SavingsSimulationPage> createState() => _SavingsSimulationPageState();
}

class _SavingsSimulationPageState extends State<SavingsSimulationPage> {
  final _form = GlobalKey<FormState>();
  final _spending = TextEditingController();
  bool _busy = false, _submitted = false;
  String? _error;
  Map<String, dynamic>? _result;
  @override
  void dispose() {
    _spending.dispose();
    super.dispose();
  }

  Future<void> _simulate() async {
    if (_busy) return;
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final data = RantauApi.data(
        await widget.api.request(
          'POST',
          '/api/v1/finance/simulations/daily-spending',
          private: true,
          body: {'daily_spending': int.parse(_spending.text)},
        ),
      );
      // Validate before presenting a server result. The target is the active period.
      if (data['simulated_runway_days'] is! num ||
          data['daily_spending'] is! int ||
          data['remaining_days'] is! int ||
          data['enough_until_next_income'] is! bool) {
        throw ApiFailure(tr("Respons simulasi tidak lengkap. Coba lagi."), 502);
      }
      if (mounted) setState(() => _result = data);
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final result = _result;
    final current = (result?['current_runway_days'] as num?)?.toDouble();
    final simulated = (result?['simulated_runway_days'] as num?)?.toDouble();
    final difference = current == null || simulated == null
        ? null
        : simulated - current;
    return FinancePage(
      children: [
        FinanceHeader(
          tr("Simulasi Hemat"),
          tr("Estimasi ketahanan dana berdasarkan transaksi."),
        ),
        Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: RantauLabeledField(
            fieldKey: const Key('simulation-spending'),
            label: tr("Pengeluaran per Hari"),
            controller: _spending,
            prefixText: 'Rp ',
            hint: '50000',
            enabled: !_busy,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(15),
            ],
            validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                ? 'Masukkan nominal lebih dari 0.'
                : null,
            onChanged: (_) => setState(() {
              _result = null;
              _error = null;
            }),
            onSubmitted: (_) => _simulate(),
          ),
        ),
        const SizedBox(height: 28),
        Text('Target', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        InsightPanel(
          padding: const EdgeInsets.all(14),
          child: Text(
            insightDays(
              (result?['remaining_days'] as num?) ??
                  widget.summary.remainingDays,
            ),
            style: const TextStyle(fontSize: 12),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr("Mengikuti tanggal pemasukan pada periode aktif."),
          style: TextStyle(fontSize: 11),
        ),
        const SizedBox(height: 28),
        FinanceAction(
          key: const Key('simulation-submit'),
          label: tr("Hitung"),
          busy: _busy,
          onPressed: _simulate,
        ),
        if (_error != null) ...[
          const SizedBox(height: 24),
          FinanceError(_error!),
        ],
        if (result != null) ...[
          const SizedBox(height: 32),
          InsightPanel(
            border: false,
            color: result['enough_until_next_income'] == true
                ? FinanceColors.mintPanel
                : FinanceColors.redPanel,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr("Runway Simulasi"),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 20),
                Text(
                  insightDays(simulated),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 20),
                Text(
                  tr("Jika belanja {p0} per hari", [
                    formatRupiah(result['daily_spending'] as int),
                  ]),
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          InsightMetrics(
            firstLabel: tr("Sebelumnya"),
            firstValue: insightDays(current),
            secondLabel: tr("Simulasi"),
            secondValue: insightDays(simulated),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: FinanceColors.cyanPanel,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  difference == null
                      ? tr("Estimasi Simulasi")
                      : difference > 0
                      ? tr("Lebih Lama {p0}", [insightDays(difference)])
                      : difference < 0
                      ? tr("Lebih Cepat Habis")
                      : tr("Ketahanan Dana Tetap"),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (difference != null && difference < 0)
                  Text(
                    tr("Runway berkurang {p0} dari kondisi saat ini.", [
                      insightDays(-difference),
                    ]),
                    style: const TextStyle(fontSize: 12, height: 1.6),
                  ),
                Text(
                  tr(
                    "Ini hanya simulasi. Perilaku belanja aktual akan menentukan hasil. Tidak ada transaksi yang disimpan.",
                  ),
                  style: TextStyle(fontSize: 12, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

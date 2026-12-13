import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/transactions_api.dart';
import 'transaction_row.dart';

class TransactionSuccessPage extends StatelessWidget {
  const TransactionSuccessPage({
    super.key,
    required this.item,
    required this.onDone,
    this.edited = false,
  });
  final FinanceTransaction item;
  final VoidCallback onDone;
  final bool edited;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return FinancePage(
      children: [
        FinanceHeader(
          tr("Transaksi Tersimpan"),
          tr("Catatan keuanganmu telah diperbarui."),
          onBack: onDone,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: FinanceColors.mintPanel,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: FinanceColors.shadow,
                blurRadius: 7,
                offset: Offset(1, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Image.asset(
                'assets/finance/success_mascot.png',
                width: 160,
                height: 150,
                cacheWidth: 640,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 28),
              Text(
                edited ? tr("Berhasil diperbarui!") : tr("Berhasil dicatat!"),
                textAlign: TextAlign.center,
                style: financeHeading(context),
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  "{p0} {p1} {p2} di riwayat. Ringkasan keuangan telah diperbarui oleh sistem.",
                  [
                    item.isIncome ? tr("Pemasukan") : tr("Pengeluaran"),
                    formatRupiah(item.amount),
                    edited ? tr("diperbarui") : tr("ditambahkan"),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        TransactionRow(item: item, neutral: true),
        const SizedBox(height: 32),
        FinanceAction(label: tr("Kembali"), onPressed: onDone),
      ],
    );
  }
}

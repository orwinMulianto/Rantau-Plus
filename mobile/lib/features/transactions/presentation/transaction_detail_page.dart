import '../../../core/localization/category_labels.dart';
import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/transactions_api.dart';

class TransactionDetailPage extends StatefulWidget {
  const TransactionDetailPage({
    super.key,
    required this.item,
    required this.api,
    required this.onEdit,
    required this.onDeleted,
  });
  final FinanceTransaction item;
  final TransactionsApi api;
  final VoidCallback onEdit;
  final ValueChanged<TransactionMutation> onDeleted;
  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  bool _busy = false;
  bool _confirming = false;
  String? _error;
  Future<void> _delete() async {
    if (_busy || _confirming || widget.item.obligationPayment) return;
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr("Hapus transaksi?"), style: financeHeading(context)),
                const SizedBox(height: 8),
                Text(
                  tr(
                    "Transaksi {p0} sebesar {p1} akan dihapus. Dana tersedia ikut dihitung ulang.",
                    [widget.item.title, formatRupiah(widget.item.amount)],
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 40),
                FinanceAction(
                  label: tr("Ya, Hapus"),
                  danger: true,
                  onPressed: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 24),
                FinanceAction(
                  label: tr("Batal"),
                  secondary: true,
                  onPressed: () => Navigator.pop(context, false),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
    _confirming = false;
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final mutation = await widget.api.delete(widget.item.id);
      if (!mounted) return;
      setState(() => _busy = false);
      widget.onDeleted(mutation);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = authErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final item = widget.item;
    return PopScope<Object?>(
      canPop: !_busy,
      child: FinancePage(
        children: [
          FinanceHeader(
            tr("Detail Transaksi"),
            tr("Rincian aktivitas yang telah dicatat."),
            onBack: _busy ? () {} : null,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: Colors.white,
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
                FinanceIcon(
                  financeCategoryIcon(item.categoryName),
                  background: Colors.white,
                  size: 50,
                ),
                const SizedBox(height: 20),
                Text(
                  item.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Text(
                  '${item.isIncome ? '+' : '−'}${formatRupiah(item.amount)}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: item.isIncome
                        ? FinanceColors.mint
                        : FinanceColors.red,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.isIncome ? tr("Pemasukan") : tr("Pengeluaran"),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: item.isIncome
                          ? AppColors.textPrimary
                          : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _DetailRow(
            icon: financeCategoryIcon(item.categoryName),
            label: tr("Kategori"),
            value: categoryLabel(
              item.categoryName,
              isDefault: item.categoryIsDefault,
            ),
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: 'calendar',
            label: tr("Tanggal"),
            value: financeDate(item.date),
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: 'receipt',
            label: tr("Catatan"),
            value: item.note ?? tr("Tidak ada catatan"),
          ),
          if (item.obligationPayment)
            Padding(
              padding: EdgeInsets.only(top: 16),
              child: RantauNotice(
                tr(
                  "Ini transaksi pelunasan tagihan. Hanya catatan yang dapat diubah; transaksi tidak dapat dihapus.",
                ),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            FinanceError(_error!),
          ],
          const SizedBox(height: 32),
          FinanceAction(
            label: tr("Edit Transaksi"),
            onPressed: _busy ? null : widget.onEdit,
          ),
          const SizedBox(height: 24),
          FinanceAction(
            label: tr("Hapus Transaksi"),
            danger: true,
            busy: _busy,
            onPressed: _busy || item.obligationPayment
                ? null
                : () => unawaited(_delete()),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final String icon, label, value;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightBlue),
      ),
      child: Row(
        children: [
          FinanceIcon(icon),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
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
    );
  }
}

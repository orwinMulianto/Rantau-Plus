import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/widgets/auth_widgets.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/obligations_api.dart';
import 'plan_widgets.dart';

class BillDetailPage extends StatefulWidget {
  const BillDetailPage({
    super.key,
    required this.item,
    required this.api,
    required this.today,
    required this.onChanged,
    required this.onDeleted,
  });
  final Bill item;
  final ObligationsApi api;
  final DateTime? today;
  final void Function(BillMutation mutation, bool paid) onChanged;
  final ValueChanged<BillMutation> onDeleted;
  @override
  State<BillDetailPage> createState() => _BillDetailPageState();
}

class _BillDetailPageState extends State<BillDetailPage> {
  late Bill _item = widget.item;
  Bill? _next;
  bool _busy = false, _confirming = false;
  String? _error;

  /// Days until the bill falls due, or null when the account date is unknown.
  int? get _daysUntilDue {
    final today = widget.today;
    if (today == null) return null;
    final due = DateTime.parse(_item.dueDate);
    return DateTime.utc(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  }

  String _payMessage() {
    final days = _daysUntilDue;
    final next = nextBillDueDate(_item);
    return [
      if (days != null && days > 7)
        tr("Tagihan ini baru jatuh tempo {p0}.", [
          financeDate(_item.dueDate, short: true),
        ]),
      tr(
        "{p0} {p1} akan menjadi pengeluaran dan tidak lagi mengurangi dana tersedia sebagai kewajiban tertunda.",
        [_item.name, formatRupiah(_item.amount)],
      ),
      if (next != null)
        tr("Tagihan berikutnya jatuh tempo {p0} akan dibuat otomatis.", [
          financeDate(next, short: true),
        ]),
    ].join(' ');
  }

  Future<void> _act({required bool delete}) async {
    if (_busy || _confirming || (!delete && _item.paid)) return;
    _confirming = true;
    final early = (_daysUntilDue ?? 0) > 7;
    final confirmed = await confirmPlanAction(
      context,
      title: delete
          ? tr("Hapus tagihan?")
          : early
          ? tr("Bayar lebih awal?")
          : tr("Sudah membayar tagihan?"),
      message: delete
          ? _item.paid
                ? tr(
                    "Tagihan {p0} akan dihapus. Transaksi pelunasannya tetap ada di riwayat.",
                    [_item.name],
                  )
                : tr(
                    "Tagihan {p0} akan dihapus. Dana tersedia akan diperbarui.",
                    [_item.name],
                  )
          : _payMessage(),
      confirmLabel: delete ? tr("Ya, Hapus") : tr("Ya, Sudah Lunas"),
      cancelLabel: delete ? tr("Batal") : tr("Belum"),
      danger: delete,
      paid: !delete,
    );
    _confirming = false;
    if (!mounted || !confirmed) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = delete
          ? await widget.api.delete(_item.id)
          : await widget.api.pay(_item.id);
      if (!mounted) return;
      if (delete) {
        widget.onDeleted(result);
        return;
      }
      if (result.bill == null) throw const FormatException('Missing paid bill');
      setState(() {
        _item = result.bill!;
        _next = result.next;
        _busy = false;
      });
      widget.onChanged(result, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = authErrorMessage(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PopScope<Object?>(
      canPop: !_busy,
      child: FinancePage(
        children: [
          FinanceHeader(
            tr("Detail Tagihan"),
            tr("Cek jadwal dan selesaikan pembayaran."),
            onBack: _busy ? () {} : null,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: _item.paid
                  ? FinanceColors.mintPanel
                  : FinanceColors.redPanel,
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
                SizedBox(
                  width: 24,
                  height: 24,
                  child: SvgPicture.asset(
                    'assets/finance/${planIcon(_item.name) == 'home' ? 'bill_home' : planIcon(_item.name)}.svg',
                    colorFilter: const ColorFilter.mode(
                      AppColors.primary,
                      BlendMode.srcIn,
                    ),
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _item.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Text(
                  formatRupiah(_item.amount),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          PlanRow(
            title: _item.name,
            subtitle: financeDate(_item.dueDate, short: true),
            icon: planIcon(_item.name),
            trailing: planDueLabel(_item.dueDate, widget.today),
          ),
          const SizedBox(height: 12),
          PlanRow(
            title: 'Status',
            subtitle: _item.paid
                ? tr("Dibayar {p0}", [
                    financeDate(_item.paidDate ?? _item.dueDate, short: true),
                  ])
                : tr("Belum lunas"),
            icon: 'bill_status',
            badges: [if (_item.paid) const PlanBadge.paid()],
          ),
          if (_next != null) ...[
            const SizedBox(height: 12),
            PlanRow(
              key: const Key('bill-next'),
              title: tr("Tagihan berikutnya"),
              subtitle: tr("Jatuh tempo {p0}", [
                financeDate(_next!.dueDate, short: true),
              ]),
              icon: 'calendar',
              trailing: formatRupiah(_next!.amount),
            ),
          ],
          const SizedBox(height: 12),
          PlanRow(
            title: tr("Catatan"),
            subtitle: _item.note?.trim().isNotEmpty == true
                ? _item.note!
                : tr("Tidak ada catatan"),
            icon: 'receipt',
          ),
          if (_item.frequency != null) ...[
            const SizedBox(height: 12),
            PlanRow(
              title: tr("Pengulangan"),
              subtitle: _item.frequency == 'WEEKLY'
                  ? tr("Setiap minggu")
                  : tr("Setiap bulan"),
              icon: 'calendar',
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 20),
            FinanceError(_error!),
          ],
          const SizedBox(height: 32),
          FinanceAction(
            key: const Key('bill-mark-paid'),
            label: _item.paid ? tr("Lunas") : tr("Tandai Lunas"),
            busy: _busy,
            onPressed: _busy || _item.paid ? null : () => _act(delete: false),
          ),
          const SizedBox(height: 24),
          FinanceAction(
            key: const Key('bill-delete'),
            label: tr("Hapus Tagihan"),
            danger: true,
            onPressed: _busy ? null : () => _act(delete: true),
          ),
        ],
      ),
    );
  }
}

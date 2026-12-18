import 'package:rantau_plus/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/format/finance_format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/finance_list_page.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../data/obligations_api.dart';
import '../data/plans_controller.dart';
import '../data/reminder_repository.dart';
import 'plan_widgets.dart';

class PlansPage extends StatefulWidget {
  const PlansPage({
    super.key,
    required this.controller,
    required this.onAddBill,
    required this.onAddReminder,
    required this.onOpenBill,
    required this.onOpenReminder,
  });
  final PlansController controller;
  final VoidCallback onAddBill, onAddReminder;
  final ValueChanged<Bill> onOpenBill;
  final ValueChanged<LifeReminder> onOpenReminder;
  @override
  State<PlansPage> createState() => _PlansPageState();
}

/// When an unpaid bill falls due, relative to the account's today.
enum BillGroup { overdue, soon, later }

/// Unpaid bills due within this many days count as [BillGroup.soon].
const billSoonDays = 7;

int billDaysUntilDue(Bill bill, DateTime today) {
  final due = DateTime.parse(bill.dueDate);
  return DateTime.utc(
    due.year,
    due.month,
    due.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
}

BillGroup billGroup(Bill bill, DateTime today) {
  final days = billDaysUntilDue(bill, today);
  if (days < 0) return BillGroup.overdue;
  return days <= billSoonDays ? BillGroup.soon : BillGroup.later;
}

class _PlansPageState extends State<PlansPage> {
  bool _showPaid = false;

  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.load());
  }

  Widget _billRow(Bill bill, DateTime? today) {
    final String subtitle;
    if (bill.paid) {
      subtitle = tr("Dibayar {p0}", [
        financeDate(bill.paidDate ?? bill.dueDate, short: true),
      ]);
    } else {
      final due = tr("Jatuh tempo {p0}", [
        financeDate(bill.dueDate, short: true),
      ]);
      subtitle = today == null
          ? due
          : '$due Â· ${planDueLabel(bill.dueDate, today)}';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlanRow(
        key: Key('bill-${bill.id}'),
        title: bill.name,
        subtitle: subtitle,
        icon: planIcon(bill.name),
        trailing: formatRupiah(bill.amount),
        badges: [
          if (bill.paid) const PlanBadge.paid(),
          if (bill.recurring) PlanBadge.recurring(bill.frequency),
        ],
        onTap: () => widget.onOpenBill(bill),
      ),
    );
  }

  /// Unpaid bills by due date, grouped when the account date is known, then
  /// a collapsed section of paid bills, newest payment first.
  List<WidgetBuilder> _billRows(PlansController c) {
    final today = c.today;
    final pending = c.bills.where((bill) => !bill.paid).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final paid = c.bills.where((bill) => bill.paid).toList()
      ..sort(
        (a, b) => (b.paidDate ?? b.dueDate).compareTo(a.paidDate ?? a.dueDate),
      );
    final rows = <WidgetBuilder>[];
    if (pending.isEmpty) {
      rows.add(
        (_) => FinanceEmpty(
          title: tr("Semua tagihan sudah lunas"),
          message: tr("Catat tagihanmu supaya tidak lupa."),
          actionLabel: tr("Tambah Tagihan"),
          onAction: widget.onAddBill,
        ),
      );
    } else if (today == null) {
      for (final bill in pending) {
        rows.add((_) => _billRow(bill, null));
      }
    } else {
      for (final group in BillGroup.values) {
        final bills = pending
            .where((bill) => billGroup(bill, today) == group)
            .toList();
        if (bills.isEmpty) continue;
        rows.add((_) => _BillGroupLabel(group));
        for (final bill in bills) {
          rows.add((_) => _billRow(bill, today));
        }
      }
    }
    if (paid.isNotEmpty) {
      rows.add(
        (_) => _PaidToggle(
          count: paid.length,
          open: _showPaid,
          onTap: () => setState(() => _showPaid = !_showPaid),
        ),
      );
      if (_showPaid) {
        for (final bill in paid) {
          rows.add((_) => _billRow(bill, today));
        }
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final reminders =
            c.reminders
                .where((r) => r.completed == (c.reminderFilter == 1))
                .toList()
              ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
        final upcoming = c.reminders.where((r) => !r.completed).toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
        final next = upcoming.isEmpty ? null : upcoming.first;
        final nextValue = next == null || c.today == null
            ? 'â€”'
            : planDueLabel(
                dateKey(next.dueAt),
                c.today,
              ).replaceFirst(' lagi', '');
        final rows = <WidgetBuilder>[
          (_) => FinanceHeader(
            tr("Rencana & Pengingat"),
            tr("Jangan sampai lupa kebutuhan wajib."),
            back: false,
          ),
          (_) => LayoutBuilder(
            builder: (context, constraints) {
              final children = [
                _PlanMetric(
                  label: tr("Tagihan Aktif"),
                  value: c.billsError != null || c.totalPending == null
                      ? 'â€”'
                      : formatRupiah(c.totalPending!),
                  asset: 'plans_bill.png',
                  bill: true,
                ),
                _PlanMetric(
                  label: tr("Pengingat"),
                  value: c.remindersError == null ? nextValue : 'â€”',
                  asset: 'plans_reminder.png',
                  bill: false,
                ),
              ];
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(14) > 21) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    children[0],
                    const SizedBox(height: 14),
                    children[1],
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: children[0]),
                  const SizedBox(width: 14),
                  Expanded(child: children[1]),
                ],
              );
            },
          ),
          (_) => const SizedBox(height: 48),
          (_) => FinanceAction(
            label: tr("Tambah Tagihan"),
            backgroundColor: AppColors.accent,
            shadowColor: AppColors.primary,
            onPressed: widget.onAddBill,
          ),
          (_) => const SizedBox(height: 18),
          (_) => FinanceAction(
            label: tr("Tambah Pengingat"),
            backgroundColor: FinanceColors.yellow,
            shadowColor: AppColors.orange,
            foregroundColor: AppColors.textPrimary,
            onPressed: widget.onAddReminder,
          ),
          (_) => const SizedBox(height: 48),
          (_) => _SectionTitle(
            tr("Daftar Tagihan"),
            tr("Pengeluaran wajib yang belum lunas."),
          ),
          (_) => const SizedBox(height: 16),
          if (c.billsBusy)
            (_) => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (c.billsError != null)
            (_) => FinanceError(c.billsError!, onRetry: c.loadBills)
          else if (c.bills.isEmpty)
            (_) => FinanceEmpty(
              title: tr("Belum ada tagihan, nih!"),
              message: tr("Catat tagihanmu supaya tidak lupa."),
              actionLabel: tr("Tambah Tagihan"),
              onAction: widget.onAddBill,
            )
          else
            ..._billRows(c),
          if (c.dateError != null)
            (_) => FinanceError(c.dateError!, onRetry: c.loadToday),
          (_) => const SizedBox(height: 36),
          (_) => _SectionTitle(
            tr("Pengingat"),
            tr("Jadwal dan aktivitas yang perlu diingat."),
          ),
          (_) => const SizedBox(height: 16),
          (_) => FinanceSegments(
            labels: [tr("Mendatang"), tr("Selesai")],
            selected: c.reminderFilter,
            onSelected: (value) => c.selectReminderFilter(value),
          ),
          (_) => const SizedBox(height: 16),
          if (c.remindersBusy)
            (_) => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (c.remindersError != null)
            (_) => FinanceError(
              c.remindersError!,
              onRetry: c.reminderRepository.available ? c.loadReminders : null,
            )
          else if (reminders.isEmpty)
            (_) => FinanceEmpty(
              title: c.reminderFilter == 0
                  ? tr("Belum ada pengingat, nih!")
                  : tr("Belum ada pengingat selesai"),
              message: tr("Buat pengingat supaya tidak lupa."),
              actionLabel: tr("Tambah Pengingat"),
              onAction: widget.onAddReminder,
            )
          else
            for (final reminder in reminders)
              (_) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PlanRow(
                  title: reminder.title,
                  subtitle:
                      '${financeDate(dateKey(reminder.dueAt), short: true)} Â· ${reminder.dueAt.hour.toString().padLeft(2, '0')}:${reminder.dueAt.minute.toString().padLeft(2, '0')}',
                  icon: reminder.category == 'FINANCE'
                      ? planIcon(reminder.title)
                      : 'calendar',
                  trailing: reminder.completed
                      ? tr("Selesai")
                      : planDueLabel(dateKey(reminder.dueAt), c.today),
                  onTap: () => widget.onOpenReminder(reminder),
                ),
              ),
        ];
        return FinanceListPage(
          onRefresh: c.load,
          header: const [],
          footer: const [],
          itemCount: rows.length,
          itemBuilder: (context, index) => rows[index](context),
        );
      },
    );
  }
}

class _BillGroupLabel extends StatelessWidget {
  const _BillGroupLabel(this.group);
  final BillGroup group;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    final label = switch (group) {
      BillGroup.overdue => tr("Terlambat"),
      BillGroup.soon => tr("7 hari ke depan"),
      BillGroup.later => tr("Nanti"),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Text(
        label,
        key: Key('bill-group-${group.name}'),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: group == BillGroup.overdue
              ? FinanceColors.red
              : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _PaidToggle extends StatelessWidget {
  const _PaidToggle({
    required this.count,
    required this.open,
    required this.onTap,
  });
  final int count;
  final bool open;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        key: const Key('bill-paid-toggle'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr("Sudah lunas ({p0})", [count]),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Icon(
                open ? Icons.expand_less : Icons.expand_more,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.subtitle);
  final String title, subtitle;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _PlanMetric extends StatelessWidget {
  const _PlanMetric({
    required this.label,
    required this.value,
    required this.asset,
    required this.bill,
  });
  final String label, value, asset;
  final bool bill;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Container(
      height: 140 + 68 * (scale - 1).clamp(0, double.infinity),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bill ? AppColors.lightBlue : FinanceColors.yellowPanel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: bill ? AppColors.lightBlue : FinanceColors.yellow,
        ),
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
            width: 51,
            height: 52,
            child: ClipRect(
              child: Stack(
                children: [
                  Positioned(
                    left: bill ? -10.46 : -6.05,
                    top: bill ? -11.7 : -6.32,
                    width: bill ? 71.925 : 64.388,
                    height: bill ? 71.5 : 64.386,
                    child: Image.asset(
                      'assets/finance/$asset',
                      cacheWidth: 216,
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.2,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

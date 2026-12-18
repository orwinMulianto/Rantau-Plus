import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/format/finance_dates.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/finance_widgets.dart';
import '../../../core/widgets/rantau_surfaces.dart';

String planIcon(String title) {
  final text = title.toLowerCase();
  if (text.contains('air') || text.contains('water')) return 'water';
  return financeCategoryIcon(title);
}

String planDueLabel(String date, DateTime? today) {
  if (today == null) return financeDate(date, short: true);
  final target = DateTime.parse(date);
  final days = DateTime.utc(
    target.year,
    target.month,
    target.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  if (days == 0) return tr("Hari ini");
  return days > 0
      ? tr("{p0} hari lagi", [days])
      : tr("Terlewat {p0} hari", [-days]);
}

class PlanRow extends StatelessWidget {
  const PlanRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.trailing,
    this.onTap,
    this.badges = const [],
  });
  final String title, subtitle, icon;
  final String? trailing;
  final VoidCallback? onTap;

  /// Small status chips shown under the subtitle, such as [PlanBadge].
  final List<Widget> badges;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final child = Container(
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
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: badges),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                trailing!,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return onTap == null
        ? child
        : RantauPressSurface(
            onTap: onTap!,
            borderRadius: BorderRadius.circular(18),
            child: child,
          );
  }
}

/// A small pill with an icon and a label, used for bill status and
/// recurrence in plan rows.
class PlanBadge extends StatelessWidget {
  const PlanBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  /// Green "Lunas" badge for a paid bill.
  const PlanBadge.paid({Key? key})
    : this(
        key: key,
        label: 'Lunas',
        icon: Icons.check_circle,
        color: FinanceColors.mintPanel,
      );

  /// Recurrence badge, such as "Setiap bulan".
  const PlanBadge.recurring(String? frequency, {Key? key})
    : this(
        key: key,
        label: frequency == 'WEEKLY' ? 'Setiap minggu' : 'Setiap bulan',
        icon: Icons.repeat,
        color: AppColors.lightBlue,
      );

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textPrimary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              tr(label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> confirmPlanAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
  bool danger = false,
  bool paid = false,
}) async =>
    await showDialog<bool>(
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
                Text(title, style: financeHeading(context)),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 40),
                FinanceAction(
                  label: confirmLabel,
                  danger: danger,
                  backgroundColor: paid ? FinanceColors.mint : null,
                  foregroundColor: paid ? AppColors.textPrimary : null,
                  shadowColor: paid ? AppColors.primary : null,
                  onPressed: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 24),
                FinanceAction(
                  label: tr(cancelLabel),
                  secondary: true,
                  onPressed: () => Navigator.pop(context, false),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    ) ??
    false;

class PlanFormLayout extends StatefulWidget {
  const PlanFormLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.dirty,
    required this.children,
  });
  final String title, subtitle;
  final bool busy, dirty;
  final List<Widget> children;
  @override
  State<PlanFormLayout> createState() => _PlanFormLayoutState();
}

class _PlanFormLayoutState extends State<PlanFormLayout> {
  bool _confirming = false;
  Future<void> _leave() async {
    if (_confirming || widget.busy) return;
    if (widget.dirty) {
      _confirming = true;
      final leave = await confirmPlanAction(
        context,
        title: tr("Buang perubahan?"),
        message: tr("Perubahan yang belum disimpan akan hilang."),
        confirmLabel: tr("Ya, Buang"),
        danger: true,
        cancelLabel: tr("Lanjut Mengisi"),
      );
      _confirming = false;
      if (!mounted || !leave) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return PopScope<Object?>(
      canPop: !widget.busy && !widget.dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: FinancePage(
        children: [
          FinanceHeader(widget.title, widget.subtitle, onBack: _leave),
          ...widget.children,
        ],
      ),
    );
  }
}

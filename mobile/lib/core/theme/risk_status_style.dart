import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Label dan warna untuk `risk_status` dari Financial Engine.
class RiskStatusStyle {
  const RiskStatusStyle._(this.label, this.background, this.foreground);

  factory RiskStatusStyle.of(String status) => switch (status) {
    'AMAN' => RiskStatusStyle._(
      tr("Aman"),
      AppColors.jejakMint,
      AppColors.batuLaut,
    ),
    'WASPADA' => RiskStatusStyle._(
      tr("Waspada"),
      AppColors.suryaPlus,
      AppColors.batuLaut,
    ),
    'BERISIKO' => RiskStatusStyle._(
      tr("Berisiko"),
      AppColors.karang,
      Colors.white,
    ),
    _ => RiskStatusStyle._(
      tr("Belum cukup data"),
      AppColors.embunPagi,
      AppColors.ombakTua,
    ),
  };

  final String label;
  final Color background;
  final Color foreground;
}

class RiskStatusChip extends StatelessWidget {
  const RiskStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final style = RiskStatusStyle.of(status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          style.label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: style.foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

import '../../../core/localization/app_language.dart';
import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/finance_widgets.dart';

String insightDays(num? value) {
  if (value == null) return tr("Belum cukup data");
  return tr("{p0} hari", [
    value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll(
          '.',
          AppLanguage.instance.locale.languageCode == 'en' ? '.' : ',',
        ),
  ]);
}

class InsightPanel extends StatelessWidget {
  const InsightPanel({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
    this.border = true,
  });
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final bool border;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: border ? Border.all(color: AppColors.lightBlue) : null,
        boxShadow: const [
          BoxShadow(
            color: FinanceColors.shadow,
            offset: Offset(0, 3),
            blurRadius: 7,
          ),
        ],
      ),
      child: child,
    );
  }
}

class InsightMetrics extends StatelessWidget {
  const InsightMetrics({
    super.key,
    required this.firstLabel,
    required this.firstValue,
    required this.secondLabel,
    required this.secondValue,
  });
  final String firstLabel, firstValue, secondLabel, secondValue;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    Widget card(String label, String value) => SizedBox(
      height: 100 * textScale.clamp(1, 2.5),
      child: InsightPanel(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: Text(
                  value,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontSize: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: card(firstLabel, firstValue)),
        const SizedBox(width: 14),
        Expanded(child: card(secondLabel, secondValue)),
      ],
    );
  }
}

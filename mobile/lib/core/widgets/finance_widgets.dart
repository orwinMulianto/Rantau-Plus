import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';
import 'auth_widgets.dart';
import 'rantau_pressable_button.dart';

abstract final class FinanceColors {
  static const mint = Color(0xFF12F1B6);
  static const yellow = Color(0xFFFFD050);
  static const red = Color(0xFFFF4D5A);
  static const mintPanel = Color(0xFF89F7DB);
  static const yellowPanel = Color(0xFFFFE9A4);
  static const redPanel = Color(0xFFFFA6AA);
  static const cyanPanel = Color(0xFFA6E6F1);
  static const shadow = Color(0x33000000);
}

TextStyle financeHeading(BuildContext context) =>
    Theme.of(context).textTheme.headlineMedium!.copyWith(height: 1.25);

class FinancePage extends StatelessWidget {
  const FinancePage({
    super.key,
    required this.children,
    this.onRefresh,
    this.controller,
    this.bottomPadding = 32,
  });
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;
  final double bottomPadding;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final padding = MediaQuery.sizeOf(context).width < 360 ? 20.0 : 32.0;
    Widget content = CustomScrollView(
      controller: controller,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding, 32, padding, bottomPadding),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    if (onRefresh != null) {
      content = RefreshIndicator(onRefresh: onRefresh!, child: content);
    }
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(bottom: false, child: content),
    );
  }
}

class FinanceHeader extends StatelessWidget {
  const FinanceHeader(
    this.title,
    this.subtitle, {
    super.key,
    this.back = true,
    this.onBack,
  });
  final String title;
  final String subtitle;
  final bool back;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (back) ...[
            IconButton(
              tooltip: tr("Kembali"),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              icon: SvgPicture.asset(
                'assets/branding/auth_back.svg',
                width: 41,
                height: 41,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: financeHeading(context)),
                const SizedBox(height: 6),
                Text(
                  subtitle,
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

class FinanceAction extends StatelessWidget {
  const FinanceAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.danger = false,
    this.secondary = false,
    this.backgroundColor,
    this.foregroundColor,
    this.shadowColor,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool danger;
  final bool secondary;
  final Color? backgroundColor, foregroundColor, shadowColor;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final background =
        backgroundColor ??
        (secondary
            ? const Color(0xFFFFF7EF)
            : danger
            ? FinanceColors.red
            : AppColors.primary);
    return RantauPressableButton(
      shadowColor: onPressed == null && !busy
          ? const Color(0xFFD6B39F)
          : shadowColor ??
                (danger
                    ? const Color(0xFFB32C33)
                    : secondary
                    ? AppColors.primary
                    : AppColors.accent),
      builder: (states) => FilledButton(
        statesController: states,
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          disabledBackgroundColor: busy ? background : const Color(0xFFDCE8EA),
          disabledForegroundColor: busy
              ? Colors.white
              : const Color(0xFF68787A),
          foregroundColor:
              foregroundColor ??
              (secondary ? AppColors.textSecondary : Colors.white),
          minimumSize: const Size(double.infinity, 48),
          side: secondary
              ? const BorderSide(color: AppColors.primary, width: 2)
              : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        child: busy
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  semanticsLabel: tr("Memproses"),
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}

String financeCategoryIcon(String name) {
  final value = name.toLowerCase();
  if (value.contains('makan') || value.contains('minum')) return 'food';
  if (value.contains('transport') || value.contains('grab')) return 'bus';
  if (value.contains('kos') || value.contains('tinggal')) return 'home';
  if (value.contains('listrik')) return 'bolt';
  if (value.contains('air bulanan') || value.contains('tagihan air')) {
    return 'water';
  }
  if (value.contains('tagihan') || value.contains('internet')) return 'receipt';
  return 'wallet';
}

class FinanceIcon extends StatelessWidget {
  const FinanceIcon(
    this.name, {
    super.key,
    this.background = AppColors.lightBlue,
    this.color = AppColors.primary,
    this.size = 42,
  });
  final String name;
  final Color background;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SvgPicture.asset(
        'assets/finance/$name.svg',
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        excludeFromSemantics: true,
      ),
    );
  }
}

class FinanceEmpty extends StatelessWidget {
  const FinanceEmpty({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Image.asset(
            'assets/finance/empty_mascot.png',
            width: 208,
            height: 180,
            cacheWidth: 640,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 16),
          Text(
            tr(title),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            tr(message),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 24),
            FinanceAction(label: tr(actionLabel!), onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

class FinanceError extends StatelessWidget {
  const FinanceError(this.message, {super.key, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RantauNotice(message, error: true),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(tr("Coba lagi"))),
      ],
    );
  }
}

class FinanceSegments extends StatelessWidget {
  const FinanceSegments({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          if (index != 0) const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: enabled ? () => onSelected(index) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: selected == index
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                backgroundColor: selected == index
                    ? AppColors.accent
                    : Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                minimumSize: const Size(48, 48),
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                labels[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected == index
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

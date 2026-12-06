import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:rantau_plus/core/theme/app_theme.dart';

class SetupProgress extends StatelessWidget {
  const SetupProgress({super.key, required this.step});
  final int step;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Semantics(
      label: tr("Langkah {p0} dari 4", [step]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (var index = 1; index <= 4; index++) ...[
                  if (index > 1)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 3,
                        color: index <= step
                            ? AppColors.accent
                            : const Color(0xFFEDEDED),
                      ),
                    ),
                  ExcludeSemantics(
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index <= step
                            ? AppColors.accent
                            : const Color(0xFFEDEDED),
                      ),
                      child: Text(
                        '$index',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: index <= step
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),
          ExcludeSemantics(
            child: Text(
              tr("Langkah {p0} dari 4", [step]),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SetupInfoRow extends StatelessWidget {
  const SetupInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.value,
    this.onTap,
    this.onDelete,
    this.leading,
  });
  final String icon;
  final Widget? leading;
  final String title;
  final String subtitle;
  final String? value;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final inlineValue =
            value != null &&
            constraints.maxWidth >= 300 &&
            MediaQuery.textScalerOf(context).scale(14) <= 18;
        final iconSize = icon == 'setup_calendar' ? 24.0 : 22.0;
        return Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: AppColors.lightBlue),
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 66),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    leading ??
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.lightBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SvgPicture.asset(
                            'assets/branding/$icon.svg',
                            width: iconSize,
                            height: iconSize,
                            excludeFromSemantics: true,
                          ),
                        ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (value != null && !inlineValue) ...[
                            const SizedBox(height: 6),
                            Text(
                              value!,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (inlineValue) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 110),
                        child: Text(
                          value!,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    if (onDelete != null)
                      IconButton(
                        tooltip: tr("Hapus {p0}", [title]),
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 20),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SetupAvailableCard extends StatelessWidget {
  const SetupAvailableCard({super.key, required this.amount});
  final String amount;
  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(
        color: AppColors.primary,
        child: Stack(
          children: [
            Positioned(
              right: 4,
              top: 25,
              child: SvgPicture.asset(
                'assets/branding/setup_sun.svg',
                width: 39,
                height: 39,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              right: -105,
              bottom: -82,
              child: SvgPicture.asset(
                'assets/branding/setup_wave_back.svg',
                width: 158,
                height: 158,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              right: -22,
              bottom: -127,
              child: SvgPicture.asset(
                'assets/branding/setup_wave_front.svg',
                width: 158,
                height: 158,
                excludeFromSemantics: true,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 24, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr("Dana Tersedia"),
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    amount,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr(
                      "Uang yang bisa digunakan setelah menyisihkan kewajiban dan cadangan.",
                    ),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

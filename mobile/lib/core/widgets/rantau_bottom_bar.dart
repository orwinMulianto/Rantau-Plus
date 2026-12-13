import 'package:rantau_plus/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_theme.dart';
import 'rantau_surfaces.dart';

class RantauBottomBar extends StatelessWidget {
  const RantauBottomBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.onRecord,
  }) : assert(currentIndex >= 0 && currentIndex <= 4 && currentIndex != 2);

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onRecord;

  static const _destinations = [
    (label: 'Beranda', asset: 'nav_home.svg'),
    (label: 'Transaksi', asset: 'nav_transactions.svg'),
    (label: 'Catat', asset: 'nav_add.svg'),
    (label: 'Rencana', asset: 'nav_plans.svg'),
    (label: 'Profil', asset: 'nav_profile.svg'),
  ];

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return Stack(
      children: [
        Positioned.fill(
          top: 24,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.lightBlue)),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(_destinations.length, (index) {
              if (index == 2) {
                return Expanded(child: _RecordButton(onTap: onRecord));
              }
              final destination = _destinations[index];
              return Expanded(
                child: _NavigationItem(
                  label: tr(destination.label),
                  asset: destination.asset,
                  selected: currentIndex == index,
                  onTap: () => onDestinationSelected(index),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.label,
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);

    final iconColor = selected
        ? AppColors.primary
        : AppColors.primary.withValues(alpha: .5);
    return Semantics(
      selected: selected,
      button: true,
      child: RantauPressSurface(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 23,
                height: 23,
                child: SvgPicture.asset(
                  'assets/icons/$asset',
                  excludeFromSemantics: true,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 11,
                  height: 14 / 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: selected
                      ? AppColors.primary
                      : AppColors.navigationInactive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context);
    return RantauPressSurface(
      onTap: onTap,
      borderRadius: BorderRadius.circular(33),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: .3),
                ),
              ),
              child: Center(
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Stack(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/nav_add.svg',
                        excludeFromSemantics: true,
                      ),
                      SvgPicture.asset(
                        'assets/icons/nav_add_foreground.svg',
                        excludeFromSemantics: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              tr("Catat"),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 11,
                height: 14 / 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

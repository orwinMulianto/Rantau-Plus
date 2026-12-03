import 'package:flutter/material.dart';

import 'app_colors.dart';

const _fontFamily = 'PlusJakartaSans';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.ombakTua).copyWith(
    primary: AppColors.ombakTua,
    onPrimary: Colors.white,
    primaryContainer: AppColors.embunPagi,
    onPrimaryContainer: AppColors.ombakTua,
    secondary: AppColors.langitRantau,
    onSecondary: AppColors.arangMalam,
    tertiary: AppColors.paruhMadu,
    onTertiary: AppColors.arangMalam,
    surface: AppColors.pasirHangat,
    onSurface: AppColors.arangMalam,
    onSurfaceVariant: AppColors.kabutBaja,
    outlineVariant: AppColors.embunPagi,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: _fontFamily);
  final text = base.textTheme;
  final radius = BorderRadius.circular(12);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.pasirHangat,
    textTheme: text.copyWith(
      // Financial Display, Page Heading, dan Card Title di Figma.
      displaySmall: text.displaySmall?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: text.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.pasirHangat,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.arangMalam,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.embunPagi),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(AppColors.kabutBaja.withValues(alpha: .25)),
      enabledBorder: border(AppColors.kabutBaja.withValues(alpha: .25)),
      focusedBorder: border(AppColors.ombakTua, 1.5),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 1.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: AppColors.ombakTua,
        side: const BorderSide(color: AppColors.ombakTua),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

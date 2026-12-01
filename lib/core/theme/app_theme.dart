import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_tokens.dart';

final ThemeData pirryDesignTheme = _buildTheme();

ThemeData _buildTheme() {
  GoogleFonts.config.allowRuntimeFetching = false;
  const colors = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.background,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onSurface,
    secondary: AppColors.onSurfaceVariant,
    onSecondary: AppColors.background,
    secondaryContainer: AppColors.surfaceHighest,
    onSecondaryContainer: AppColors.onSurface,
    tertiary: AppColors.onSurfaceVariant,
    onTertiary: AppColors.background,
    tertiaryContainer: AppColors.surfaceHigh,
    onTertiaryContainer: AppColors.onSurface,
    error: AppColors.danger,
    onError: AppColors.background,
    surface: AppColors.background,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceHighest,
    outline: AppColors.onSurfaceVariant,
    outlineVariant: AppColors.surfaceHighest,
    surfaceTint: AppColors.clear,
  );

  final base = ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: AppColors.background,
    visualDensity: VisualDensity.standard,
  );

  return base.copyWith(
    textTheme: TextTheme(
      displayLarge: GoogleFonts.urbanist(textStyle: AppType.hero),
      headlineSmall: GoogleFonts.urbanist(textStyle: AppType.title),
      titleLarge: GoogleFonts.urbanist(textStyle: AppType.amount),
      titleMedium: GoogleFonts.urbanist(textStyle: AppType.section),
      bodyLarge: GoogleFonts.urbanist(textStyle: AppType.body),
      bodyMedium: GoogleFonts.urbanist(textStyle: AppType.body),
      bodySmall: GoogleFonts.urbanist(textStyle: AppType.caption),
      labelLarge: GoogleFonts.urbanist(textStyle: AppType.body),
      labelMedium: GoogleFonts.urbanist(textStyle: AppType.filter),
      labelSmall: GoogleFonts.urbanist(textStyle: AppType.caption),
    ).apply(bodyColor: AppColors.onSurface, displayColor: AppColors.onSurface),
    cardTheme: const CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: AppColors.clear,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: AppColors.background,
        backgroundColor: AppColors.primary,
        minimumSize: const Size(AppSize.touchTarget, AppSize.primaryButton),
        shape: const StadiumBorder(),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceHigh,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        borderSide: BorderSide(color: AppColors.primary),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      modalBackgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.clear,
      dragHandleColor: AppColors.onSurfaceVariant,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
    ),
  );
}

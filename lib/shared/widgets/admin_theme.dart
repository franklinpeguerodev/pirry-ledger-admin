import 'package:flutter/material.dart';
import 'package:pirry_ledger_core/ui/pirry_theme.dart' show pirryTheme;

import '../../core/theme/app_tokens.dart';

const adminRed = Color(0xFFB51F28);
const adminInk = Color(0xFF171719);
const adminSuccessContainer = Color(0xFF262629);
const adminOnSuccessContainer = Color(0xFFF5F5F6);

ThemeData adminTheme() {
  final shared = pirryTheme();
  final scheme =
      ColorScheme.fromSeed(
        seedColor: adminInk,
        brightness: Brightness.dark,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: const Color(0xFFFF8D94),
        onPrimary: const Color(0xFF380006),
        primaryContainer: const Color(0xFF442329),
        onPrimaryContainer: const Color(0xFFFFDADD),
        secondaryContainer: const Color(0xFF29292D),
        onSecondaryContainer: const Color(0xFFF5F5F6),
        surface: const Color(0xFF0D0D0F),
        surfaceContainerLow: const Color(0xFF181719),
        surfaceContainer: const Color(0xFF201E21),
        surfaceContainerHigh: const Color(0xFF2A272B),
        onSurface: const Color(0xFFF5F5F6),
        onSurfaceVariant: const Color(0xFFBDBDC5),
        outline: const Color(0xFF85858F),
        outlineVariant: const Color(0xFF38383F),
        surfaceTint: Colors.transparent,
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: shared.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ),
  );
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: adminRed,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    listTileTheme: shared.listTileTheme.copyWith(
      tileColor: scheme.surfaceContainerLow,
      textColor: scheme.onSurface,
      iconColor: scheme.onSurfaceVariant,
    ),
    inputDecorationTheme: shared.inputDecorationTheme.copyWith(
      fillColor: scheme.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outline),
      ),
    ),
    cardTheme: shared.cardTheme.copyWith(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    floatingActionButtonTheme: shared.floatingActionButtonTheme.copyWith(
      backgroundColor: adminRed,
      foregroundColor: Colors.white,
    ),
  );
}

class AdminBrand extends StatelessWidget {
  const AdminBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AdminBrandMark(),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            'Pirry Ledger',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      ],
    );
  }
}

class AdminBrandMark extends StatelessWidget {
  const AdminBrandMark({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: adminRed,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
    ),
    child: Padding(
      padding: EdgeInsets.all(10),
      child: Icon(
        Icons.lunch_dining_rounded,
        size: AppSize.icon,
        color: Colors.white,
      ),
    ),
  );
}

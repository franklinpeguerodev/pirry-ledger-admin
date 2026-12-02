import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF0D0D0F);
  static const surface = Color(0xFF17171A);
  static const surfaceHigh = Color(0xFF1F1F24);
  static const surfaceHighest = Color(0xFF2A2A30);
  static const primary = Color(0xFFE5333F);
  static const primaryContainer = Color(0xFF3A1217);
  static const brandPanel = Color(0xFFC32132);
  static const brandPanelInset = Color(0xFFC13646);
  static const brandPanelControl = Color(0xFFD34453);
  static const onSurface = Color(0xFFF2F2F4);
  static const onSurfaceVariant = Color(0xFF9A9AA3);
  static const success = Color(0xFF3DDC84);
  static const warning = Color(0xFFFFB020);
  static const danger = Color(0xFFFF5A5F);
  static const info = Color(0xFF5AA9FF);
  static const clear = Colors.transparent;
}

abstract final class AppRadius {
  static const sm = 12.0;
  static const md = 16.0;
  static const listRow = 20.0;
  static const lg = 24.0;
  static const sheet = 28.0;
  static const pill = 999.0;
}

abstract final class AppSpace {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const screen = 20.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class AppSize {
  static const screenContentMaxWidth = 720.0;
  static const auditContentMaxWidth = 960.0;
  static const auditFilterRowMinWidth = 300.0;
  static const touchTarget = 48.0;
  static const primaryButton = 56.0;
  static const selectionIndicator = 16.0;
  static const auditUserPickerMaxWidth = 720.0;
  static const auditUserPickerMaxHeight = 480.0;
  static const auditUserSearchFieldHeight = 52.0;
  static const emptyStateTextMaxWidth = 480.0;
  static const auditEmptyStateMinHeight = 360.0;
  static const auditEmptyIconContainer = 112.0;
  static const auditEmptyIcon = 48.0;
  static const icon = 24.0;
  static const shortcutIconBackground = 48.0;
  static const shortcutMinWidth = 96.0;
  static const weeklyMetricMinWidth = 192.0;
  static const invoiceMetricMinWidth = 96.0;
}

abstract final class AppMotion {
  static const stateChange = Duration(milliseconds: 240);
  static const easing = Curves.easeOutCubic;
  static const disabled = Duration.zero;
}

abstract final class AppType {
  static const bodySize = 14.0;
  static const screenTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.18,
  );
  static const hero = TextStyle(
    fontSize: 40,
    fontWeight: FontWeight.w800,
    height: 1.08,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.18,
  );
  static const dateTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.15,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const section = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  static const body = TextStyle(
    fontSize: bodySize,
    fontWeight: FontWeight.w500,
    height: 1.25,
  );
  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.25,
  );
  static const amount = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.15,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // El rojo sobre el contenedor seleccionado cumple AA como texto grande.
  static const filter = TextStyle(fontSize: 19, fontWeight: FontWeight.w700);
}

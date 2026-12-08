import 'package:material_ui/material_ui.dart';

/// Цветовые токены. Значения синхронизированы с docs/06-design.md.
abstract final class AppColors {
  // Тёмная тема (основная)
  static const bg = Color(0xFF0E1116);
  static const surface = Color(0xFF161B22);
  static const surfaceHigh = Color(0xFF1F2630);
  static const border = Color(0xFF2A323D);
  static const textPrimary = Color(0xFFE6EDF3);
  static const textSecondary = Color(0xFF8B949E);

  // Светлая тема
  static const bgLight = Color(0xFFF6F8FA);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceHighLight = Color(0xFFEAEEF2);
  static const borderLight = Color(0xFFD0D7DE);
  static const textPrimaryLight = Color(0xFF1F2328);
  static const textSecondaryLight = Color(0xFF57606A);

  // Акценты, общие для обеих тем
  static const accent = Color(0xFF4C8DFF);
  static const success = Color(0xFF3FB950);
  static const danger = Color(0xFFF85149);
  static const warning = Color(0xFFD29922);

  /// Палитра привычек (docs/06-design.md).
  static const habitPalette = <Color>[
    Color(0xFF4C8DFF),
    Color(0xFF3FB950),
    Color(0xFFA371F7),
    Color(0xFFF778BA),
    Color(0xFFFF8A4C),
    Color(0xFFE3B341),
    Color(0xFF39C5CF),
    Color(0xFFF85149),
  ];
}

/// Шкала отступов: 4 / 8 / 12 / 16 / 24 / 32.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Горизонтальные поля экрана.
  static const screen = 16.0;
}

abstract final class AppRadius {
  static const card = 16.0;
  static const small = 10.0;
  static const pill = 999.0;
}

abstract final class AppSizes {
  static const habitCellWidth = 72.0;
  static const habitCellHeight = 80.0;
  static const habitIconCircle = 52.0;
  static const taskRowMinHeight = 56.0;
  static const checkbox = 24.0;
  static const fab = 56.0;
  static const minTapTarget = 48.0;
}

abstract final class AppDurations {
  static const habitToggle = Duration(milliseconds: 150);
  static const taskStrike = Duration(milliseconds: 200);
  static const moveToCompleted = Duration(milliseconds: 250);
  static const sheetOpen = Duration(milliseconds: 250);
}

import 'package:material_ui/material_ui.dart';

/// App colors: calm green for money, red for spending.
class AppColors {
  static const seed = Color(0xFF1B8A5A);
  static const income = Color(0xFF1B8A5A);
  static const expense = Color(0xFFD64545);
  static const warning = Color(0xFFF2A007);
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.seed,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: const CircleBorder(),
    ),
  );
}

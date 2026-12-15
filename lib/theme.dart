import 'package:material_ui/material_ui.dart';

/// EKD Connect tokens (PRD §16.4 / MTG-110). Keep in sync with web/desktop CSS.
class EkdColors {
  static const brown = Color(0xFF1F1C18);
  static const gold = Color(0xFFC8A061);
  static const lightGold = Color(0xFFD4AF6A);
  static const maroon = Color(0xFF8E0E00);
  static const navy = Color(0xFF182E5F);
  static const ivory = Color(0xFFFDF9F2);
  static const charcoal = Color(0xFF1A1A1A);
  static const roomBg = Color(0xFF14120F);
  static const roomSurface = Color(0xFF1F1C18);
  static const roomElevated = Color(0xFF29251F);
}

ThemeData buildEkdTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: EkdColors.ivory,
    colorScheme: ColorScheme.light(
      primary: EkdColors.navy,
      secondary: EkdColors.gold,
      error: EkdColors.maroon,
      surface: EkdColors.ivory,
      onPrimary: EkdColors.ivory,
      onSecondary: EkdColors.charcoal,
      onSurface: EkdColors.charcoal,
    ),
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: EkdColors.ivory,
      foregroundColor: EkdColors.brown,
      elevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: EkdColors.gold,
        foregroundColor: EkdColors.charcoal,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: EkdColors.navy,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: EkdColors.navy.withValues(alpha: 0.35)),
      ),
    ),
  );
}


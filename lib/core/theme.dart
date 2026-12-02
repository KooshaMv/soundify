import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Palette + typography for Soundify. Dark mode is the default; a light
/// theme is provided too. The accent follows the app icon: signal-red.
class AppColors {
  static const darkBackground = Color(0xFF121212);
  static const darkSurface = Color(0xFF1E1C1A);
  static const darkSurfaceHigh = Color(0xFF26241F);
  static const darkText = Color(0xFFF5F2EA);
  static const darkMuted = Color(0xFF9A9284);
  static const accent = Color(0xFFE8382E);
  static const accentDark = Color(0xFFCF3127);

  static const lightBackground = Color(0xFFF5F2EA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceHigh = Color(0xFFFFFDF5);
  static const lightText = Color(0xFF191714);
  static const lightMuted = Color(0xFF6B655A);
}

final ThemeData darkTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.darkBackground,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    secondary: Color(0xFFF4BE2A),
    surface: AppColors.darkSurface,
    onSurface: AppColors.darkText,
    onSurfaceVariant: AppColors.darkMuted,
    outline: Color(0xFF4A4740),
  ),
  fontFamily: 'Vazirmatn',
  splashFactory: InkRipple.splashFactory,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.darkBackground,
    foregroundColor: AppColors.darkText,
    elevation: 0,
    centerTitle: true,
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  ),
  textTheme: const TextTheme(
    headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.4),
    headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.4),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5),
    bodyMedium: TextStyle(fontSize: 14, height: 1.6),
    bodySmall: TextStyle(fontSize: 12, color: AppColors.darkMuted, height: 1.6),
  ),
);

final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  scaffoldBackgroundColor: AppColors.lightBackground,
  colorScheme: const ColorScheme.light(
    primary: AppColors.accentDark,
    onPrimary: Colors.white,
    secondary: Color(0xFF8A6E24),
    surface: AppColors.lightSurface,
    onSurface: AppColors.lightText,
    onSurfaceVariant: AppColors.lightMuted,
    outline: Color(0xFFD8D0C0),
  ),
  fontFamily: 'Vazirmatn',
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.lightBackground,
    foregroundColor: AppColors.lightText,
    elevation: 0,
    centerTitle: true,
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  ),
  textTheme: const TextTheme(
    headlineLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.4),
    headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.4),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5),
    bodyMedium: TextStyle(fontSize: 14, height: 1.6),
    bodySmall: TextStyle(fontSize: 12, color: AppColors.lightMuted, height: 1.6),
  ),
);

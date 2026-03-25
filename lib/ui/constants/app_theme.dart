import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:project_prm/ui/constants/app_colors.dart';

/// Builds the light and dark themes used by the admin application.
class AppTheme {
  const AppTheme._();

  /// Creates the light theme for the admin application.
  static ThemeData light() {
    final TextTheme textTheme = GoogleFonts.manropeTextTheme();
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.amber,
        primary: AppColors.ink,
        secondary: AppColors.amber,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF7F4EF),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.sand.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  /// Creates the dark theme for the admin application.
  static ThemeData dark() {
    final TextTheme textTheme = GoogleFonts.manropeTextTheme(
      ThemeData.dark().textTheme,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        brightness: Brightness.dark,
        seedColor: AppColors.amber,
        primary: AppColors.amber,
        secondary: AppColors.warning,
        surface: const Color(0xFF1A1F2B),
      ),
      scaffoldBackgroundColor: const Color(0xFF10141D),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF1A1F2B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

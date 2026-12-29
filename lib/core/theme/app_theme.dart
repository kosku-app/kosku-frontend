import 'package:flutter/material.dart';

class AppThemePreset {
  final String name;
  final Color color;

  const AppThemePreset({required this.name, required this.color});
}

class AppTheme {
  static const List<AppThemePreset> presets = [
    AppThemePreset(name: 'Emerald', color: Color(0xFF0F766E)),
    AppThemePreset(name: 'Lavender', color: Color(0xFF8B5CF6)),
    AppThemePreset(name: 'Ocean', color: Color(0xFF3B82F6)),
    AppThemePreset(name: 'Sunset', color: Color(0xFFF97316)),
  ];

  static const Color expenseColor = Color(0xFFEF4444);
  static const Color incomeColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);

  static ThemeData light(Color seedColor) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
      primary: seedColor,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Color(0xFF0F172A),
      ),
    );
  }

  static ThemeData dark(Color seedColor) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
      surface: const Color(0xFF1E293B),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0F172A),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Color(0xFFF8FAFC),
      ),
    );
  }
}
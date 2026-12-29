import 'package:flutter/material.dart';
import 'package:kosku_app/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _keyThemeMode = 'kosku_theme_mode';
  static const String _keySeedColor = 'kosku_seed_color';

  ThemeMode _themeMode = ThemeMode.light;
  Color _seedColor = AppTheme.presets.first.color;

  ThemeMode get themeMode => _themeMode;
  Color get seedColor => _seedColor;

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final modeIndex = prefs.getInt(_keyThemeMode);
    final colorValue = prefs.getInt(_keySeedColor);

    if (modeIndex != null &&
        modeIndex >= 0 &&
        modeIndex < ThemeMode.values.length) {
      _themeMode = ThemeMode.values[modeIndex];
    }
    if (colorValue != null) {
      _seedColor = Color(colorValue);
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyThemeMode, mode.index);
  }

  Future<void> setSeedColor(Color color) async {
    _seedColor = color;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    // Jika memakai Flutter versi lama (<3.27) dan muncul error, ganti jadi color.value
    await prefs.setInt(_keySeedColor, color.toARGB32());
  }
}
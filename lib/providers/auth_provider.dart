import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  static const String _keyIsLoggedIn = 'kosku_is_logged_in';
  static const String _keyUsername = 'kosku_username';
  static const String _keyDisplayName = 'kosku_display_name';

  bool _isLoggedIn = false;
  bool _isLoading = false;
  String _username = '';
  String _displayName = 'Anak Kos';

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String get username => _username;
  String get displayName => _displayName;

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    _username = prefs.getString(_keyUsername) ?? '';
    _displayName = prefs.getString(_keyDisplayName) ?? 'Anak Kos';
    notifyListeners();
  }

  /// Mengembalikan null jika login berhasil, atau pesan error jika gagal.
  Future<String?> login({
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Simulasi jeda jaringan (nanti diganti request dio ke MockAPI)
      await Future.delayed(const Duration(milliseconds: 600));

      final cleanUser = username.trim().toLowerCase();
      final cleanPass = password.trim();

      if (cleanUser == 'budgetin' && cleanPass == 'budgetin123') {
        _isLoggedIn = true;
        _username = cleanUser;
        _displayName = 'Anak Kos';

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_keyIsLoggedIn, true);
        await prefs.setString(_keyUsername, _username);
        await prefs.setString(_keyDisplayName, _displayName);

        return null;
      }

      return 'Username atau password salah. Gunakan budgetin / budgetin123.';
    } catch (_) {
      return 'Server tidak dapat dihubungi. Periksa koneksi internet kamu.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUsername);
    await prefs.remove(_keyDisplayName);

    _isLoggedIn = false;
    _username = '';
    _displayName = 'Anak Kos';
    notifyListeners();
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  static const String _keyIsLoggedIn = 'kosku_is_logged_in';
  static const String _keyUsername = 'kosku_username';
  static const String _keyDisplayName = 'kosku_display_name';
  static const String _keyAccounts = 'kosku_registered_accounts';

  bool _isLoggedIn = false;
  bool _isLoading = false;
  String _username = '';
  String _displayName = 'Anak Kos';

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String get username => _username;
  String get displayName => _displayName;

  Map<String, dynamic> _decodeAccounts(SharedPreferences prefs) {
    final raw = prefs.getString(_keyAccounts);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Data akun lokal tidak valid.');
    }
    return decoded;
  }

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    _username = prefs.getString(_keyUsername) ?? '';
    _displayName = prefs.getString(_keyDisplayName) ?? 'Anak Kos';
    notifyListeners();
  }

  /// Mengembalikan null jika registrasi berhasil, atau pesan error jika gagal.
  Future<String?> register({
    required String username,
    required String password,
    String? displayName,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final cleanUser = username.trim().toLowerCase();
      final cleanPass = password.trim();
      final cleanDisplayName =
          (displayName != null && displayName.trim().isNotEmpty)
          ? displayName.trim()
          : cleanUser;

      if (cleanUser.isEmpty) {
        return 'Username tidak boleh kosong.';
      }
      if (cleanUser.length < 3) {
        return 'Username minimal 3 karakter.';
      }
      if (RegExp(r'\s').hasMatch(cleanUser)) {
        return 'Username tidak boleh mengandung spasi.';
      }
      if (cleanUser == 'budgetin') {
        return 'Username "budgetin" sudah dipakai oleh akun demo.';
      }
      if (cleanPass.length < 6) {
        return 'Password minimal 6 karakter.';
      }

      await Future.delayed(const Duration(milliseconds: 600));

      final prefs = await SharedPreferences.getInstance();
      final accounts = _decodeAccounts(prefs);

      if (accounts.containsKey(cleanUser)) {
        return 'Username sudah terdaftar. Gunakan username lain.';
      }

      accounts[cleanUser] = {
        'password': cleanPass,
        'displayName': cleanDisplayName,
      };
      await prefs.setString(_keyAccounts, jsonEncode(accounts));

      return null;
    } catch (_) {
      return 'Gagal mendaftarkan akun. Coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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

      final prefs = await SharedPreferences.getInstance();
      final accounts = _decodeAccounts(prefs);
      final userData = accounts[cleanUser];

      if (userData is Map && userData['password'] == cleanPass) {
        final savedDisplayName = (userData['displayName'] as String?)?.trim();
        _isLoggedIn = true;
        _username = cleanUser;
        _displayName = (savedDisplayName != null && savedDisplayName.isNotEmpty)
            ? savedDisplayName
            : cleanUser;

        await prefs.setBool(_keyIsLoggedIn, true);
        await prefs.setString(_keyUsername, _username);
        await prefs.setString(_keyDisplayName, _displayName);

        return null;
      }

      return 'Username atau password salah. Cek kembali akunmu atau gunakan budgetin / budgetin123.';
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

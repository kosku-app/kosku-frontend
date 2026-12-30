import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  static const String _keyIsLoggedIn = 'kosku_is_logged_in';
  static const String _keyUsername = 'kosku_username';
  static const String _keyDisplayName = 'kosku_display_name';
  static const String _keyAccounts = 'kosku_registered_accounts';
  static const String _keyAvatarPath = 'kosku_avatar_path';
  static const String _keyDemoProfile = 'kosku_demo_profile';

  bool _isLoggedIn = false;
  bool _isLoading = false;
  String _username = '';
  String _displayName = 'Anak Kos';
  String? _avatarPath;

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String get username => _username;
  String get displayName => _displayName;
  String? get avatarPath => _avatarPath;

  Map<String, dynamic> _decodeAccounts(SharedPreferences prefs) {
    final raw = prefs.getString(_keyAccounts);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Data akun lokal tidak valid.');
    }
    return decoded;
  }

  Map<String, dynamic> _decodeDemoProfile(SharedPreferences prefs) {
    final raw = prefs.getString(_keyDemoProfile);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Data profil demo tidak valid.');
    }
    return decoded;
  }

  Map<String, dynamic> _readProfile(
    SharedPreferences prefs,
    String username,
  ) {
    if (username == 'budgetin') return _decodeDemoProfile(prefs);

    final account = _decodeAccounts(prefs)[username];
    if (account is Map) return Map<String, dynamic>.from(account);
    return {};
  }

  String? _profileString(Map<String, dynamic> profile, String key) {
    final value = profile[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  Future<String?> _existingAvatarPath(String? avatarPath) async {
    if (kIsWeb || avatarPath == null || avatarPath.isEmpty) return null;
    try {
      return await File(avatarPath).exists() ? avatarPath : null;
    } on FileSystemException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  Future<void> _saveSessionProfile(
    SharedPreferences prefs, {
    required String displayName,
    required String? avatarPath,
  }) async {
    if (!await prefs.setString(_keyDisplayName, displayName)) {
      throw StateError('Nama profil gagal disimpan ke sesi.');
    }
    final savedAvatar = avatarPath == null
        ? await prefs.remove(_keyAvatarPath)
        : await prefs.setString(_keyAvatarPath, avatarPath);
    if (!savedAvatar) {
      throw StateError('Foto profil gagal disimpan ke sesi.');
    }
  }

  Future<void> _deleteAvatarIfOwned(String? avatarPath) async {
    if (kIsWeb || avatarPath == null || avatarPath.isEmpty) return;

    final documents = await getApplicationDocumentsDirectory();
    final avatarsDirectory = p.normalize(
      p.absolute(p.join(documents.path, 'avatars')),
    );
    final candidate = p.normalize(p.absolute(avatarPath));
    if (!p.isWithin(avatarsDirectory, candidate)) return;

    final file = File(candidate);
    if (await file.exists()) await file.delete();
  }

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    _username = prefs.getString(_keyUsername) ?? '';
    final sessionDisplayName = prefs.getString(_keyDisplayName) ?? 'Anak Kos';
    final profile = _isLoggedIn && _username.isNotEmpty
        ? _readProfile(prefs, _username)
        : <String, dynamic>{};
    final storedDisplayName = _profileString(profile, 'displayName');
    _displayName = storedDisplayName?.trim().isNotEmpty == true
        ? storedDisplayName!.trim()
        : sessionDisplayName;
    final storedAvatarPath =
        _profileString(profile, 'avatarPath') ??
        prefs.getString(_keyAvatarPath);
    _avatarPath = _isLoggedIn
        ? await _existingAvatarPath(storedAvatarPath)
        : null;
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
      final prefs = await SharedPreferences.getInstance();

      if (cleanUser == 'budgetin' && cleanPass == 'budgetin123') {
        final profile = _decodeDemoProfile(prefs);
        final savedDisplayName = _profileString(profile, 'displayName');
        _displayName = savedDisplayName?.trim().isNotEmpty == true
            ? savedDisplayName!.trim()
            : 'Anak Kos';
        _avatarPath = await _existingAvatarPath(
          _profileString(profile, 'avatarPath'),
        );
        _isLoggedIn = true;
        _username = cleanUser;

        await prefs.setBool(_keyIsLoggedIn, true);
        await prefs.setString(_keyUsername, _username);
        await _saveSessionProfile(
          prefs,
          displayName: _displayName,
          avatarPath: _avatarPath,
        );

        return null;
      }

      final accounts = _decodeAccounts(prefs);
      final userData = accounts[cleanUser];

      if (userData is Map && userData['password'] == cleanPass) {
        final profile = Map<String, dynamic>.from(userData);
        final savedDisplayName = _profileString(profile, 'displayName')?.trim();
        _avatarPath = await _existingAvatarPath(
          _profileString(profile, 'avatarPath'),
        );
        _isLoggedIn = true;
        _username = cleanUser;
        _displayName = (savedDisplayName != null && savedDisplayName.isNotEmpty)
            ? savedDisplayName
            : cleanUser;

        await prefs.setBool(_keyIsLoggedIn, true);
        await prefs.setString(_keyUsername, _username);
        await _saveSessionProfile(
          prefs,
          displayName: _displayName,
          avatarPath: _avatarPath,
        );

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

  Future<String?> updateProfile({
    required String displayName,
    String? avatarPath,
    bool removeAvatar = false,
  }) async {
    final cleanDisplayName = displayName.trim();
    if (cleanDisplayName.isEmpty) {
      return 'Nama panggilan tidak boleh kosong.';
    }
    if (cleanDisplayName.length > 30) {
      return 'Nama panggilan maksimal 30 karakter.';
    }
    if (!_isLoggedIn || _username.isEmpty) {
      return 'Silakan masuk kembali sebelum mengubah profil.';
    }

    final previousAvatarPath = _avatarPath;
    final nextAvatarPath = removeAvatar
        ? null
        : avatarPath ?? previousAvatarPath;
    if (nextAvatarPath != null && nextAvatarPath != previousAvatarPath) {
      final existingPath = await _existingAvatarPath(nextAvatarPath);
      if (existingPath == null) {
        return 'File foto profil tidak ditemukan.';
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      if (_username == 'budgetin') {
        final profile = _decodeDemoProfile(prefs)
          ..['displayName'] = cleanDisplayName;
        if (nextAvatarPath == null) {
          profile.remove('avatarPath');
        } else {
          profile['avatarPath'] = nextAvatarPath;
        }
        if (!await prefs.setString(_keyDemoProfile, jsonEncode(profile))) {
          return 'Profil tidak dapat disimpan. Coba lagi.';
        }
      } else {
        final accounts = _decodeAccounts(prefs);
        final rawAccount = accounts[_username];
        if (rawAccount is! Map) {
          return 'Data akun tidak ditemukan. Silakan masuk kembali.';
        }
        final account = Map<String, dynamic>.from(rawAccount)
          ..['displayName'] = cleanDisplayName;
        if (nextAvatarPath == null) {
          account.remove('avatarPath');
        } else {
          account['avatarPath'] = nextAvatarPath;
        }
        accounts[_username] = account;
        if (!await prefs.setString(_keyAccounts, jsonEncode(accounts))) {
          return 'Profil tidak dapat disimpan. Coba lagi.';
        }
      }

      await _saveSessionProfile(
        prefs,
        displayName: cleanDisplayName,
        avatarPath: nextAvatarPath,
      );
      _displayName = cleanDisplayName;
      _avatarPath = nextAvatarPath;
      notifyListeners();
    } catch (_) {
      return 'Gagal menyimpan profil. Coba lagi.';
    }

    if (previousAvatarPath != nextAvatarPath) {
      try {
        await _deleteAvatarIfOwned(previousAvatarPath);
      } on FileSystemException {
        return 'Profil tersimpan, tetapi foto lama gagal dihapus.';
      } on PlatformException {
        return 'Profil tersimpan, tetapi foto lama gagal dihapus.';
      } on Exception {
        return 'Profil tersimpan, tetapi foto lama gagal dihapus.';
      }
    }
    return null;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUsername);
    await prefs.remove(_keyDisplayName);
    await prefs.remove(_keyAvatarPath);

    _isLoggedIn = false;
    _username = '';
    _displayName = 'Anak Kos';
    _avatarPath = null;
    notifyListeners();
  }
}

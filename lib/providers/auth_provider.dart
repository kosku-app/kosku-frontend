import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kosku_app/config/supabase_config.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  final SupabaseClient _client;

  bool _isLoggedIn = false;
  bool _isLoading = false;
  String _userId = '';
  String _email = '';
  String _username = '';
  String _displayName = 'Anak Kos';
  String? _avatarPath;
  String? _errorMessage;
  int _authGeneration = 0;

  AuthProvider({SupabaseClient? client}) : _client = client ?? supabase;

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String get userId => _userId;
  String get email => _email;
  String get username => _username;
  String get displayName => _displayName;
  String? get avatarPath => _avatarPath;
  String? get errorMessage => _errorMessage;

  String _avatarPreferenceKey(String userId) => 'kosku_avatar_path_$userId';

  String _fallbackUsername(User user) {
    final metadataUsername = user.userMetadata?['username']?.toString().trim();
    if (metadataUsername != null && metadataUsername.isNotEmpty) {
      return metadataUsername;
    }
    final email = user.email?.trim() ?? '';
    final prefix = email.split('@').first;
    return prefix.isEmpty ? 'anak_kos' : prefix;
  }

  String _fallbackDisplayName(User user) {
    final metadataName = user.userMetadata?['full_name']?.toString().trim();
    return metadataName == null || metadataName.isEmpty
        ? 'Anak Kos'
        : metadataName;
  }

  void _setAuthenticatedUser(User user) {
    _authGeneration++;
    _isLoggedIn = true;
    _userId = user.id;
    _email = user.email ?? '';
    _username = _fallbackUsername(user);
    _displayName = _fallbackDisplayName(user);
    _avatarPath = null;
  }

  Future<String?> _existingAvatarPath(String? path) async {
    if (kIsWeb || path == null || path.isEmpty) return null;
    try {
      return await File(path).exists() ? path : null;
    } on FileSystemException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  Future<void> _loadProfile(User user) async {
    final generation = _authGeneration;
    final profile = await _client
        .from('profiles')
        .select('username, full_name')
        .eq('id', user.id)
        .maybeSingle();
    if (!_isCurrentUser(generation, user.id)) return;

    Map<String, dynamic> row;
    if (profile == null) {
      row = {
        'id': user.id,
        'username': _fallbackUsername(user),
        'full_name': _fallbackDisplayName(user),
      };
      await _client.from('profiles').upsert(row, onConflict: 'id');
      if (!_isCurrentUser(generation, user.id)) return;
    } else {
      row = Map<String, dynamic>.from(profile);
    }

    final username = row['username']?.toString().trim() ?? '';
    final fullName = row['full_name']?.toString().trim() ?? '';
    _username = username.isEmpty ? _fallbackUsername(user) : username;
    _displayName = fullName.isEmpty ? _fallbackDisplayName(user) : fullName;

    final prefs = await SharedPreferences.getInstance();
    if (!_isCurrentUser(generation, user.id)) return;
    final avatarPath = await _existingAvatarPath(
      prefs.getString(_avatarPreferenceKey(user.id)),
    );
    if (!_isCurrentUser(generation, user.id)) return;
    _avatarPath = avatarPath;
  }

  Future<void> _removeLegacyLocalAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('kosku_is_logged_in');
    await prefs.remove('kosku_username');
    await prefs.remove('kosku_display_name');
    await prefs.remove('kosku_registered_accounts');
    await prefs.remove('kosku_avatar_path');
    await prefs.remove('kosku_demo_profile');
  }

  Future<void> loadSession() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _removeLegacyLocalAccounts();
      final user = _client.auth.currentUser;
      if (user == null) {
        _clearAuthenticatedState();
        return;
      }

      _setAuthenticatedUser(user);
      try {
        await _loadProfile(user);
      } on PostgrestException {
        _errorMessage =
            'Sesi aktif, tetapi profil gagal dimuat dari Supabase. '
            'Periksa koneksi dan policy RLS.';
      }
    } catch (error) {
      _errorMessage = _authRequestError(error, 'memuat sesi');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> register({
    required String email,
    required String username,
    required String password,
    String? displayName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanEmail = email.trim().toLowerCase();
      final cleanUsername = username.trim().toLowerCase();
      final cleanDisplayName = displayName?.trim().isNotEmpty == true
          ? displayName!.trim()
          : cleanUsername;

      if (!_isValidEmail(cleanEmail)) {
        return 'Masukkan alamat email yang valid.';
      }
      if (cleanUsername.length < 3) {
        return 'Username minimal 3 karakter.';
      }
      if (RegExp(r'\s').hasMatch(cleanUsername)) {
        return 'Username tidak boleh mengandung spasi.';
      }
      if (password.length < 6) {
        return 'Password minimal 6 karakter.';
      }

      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'username': cleanUsername, 'full_name': cleanDisplayName},
      );
      final user = response.user;
      if (user == null) {
        return 'Akun belum berhasil dibuat. Silakan coba lagi.';
      }

      if (response.session != null) {
        _setAuthenticatedUser(user);
        try {
          await _client.from('profiles').upsert({
            'id': user.id,
            'username': cleanUsername,
            'full_name': cleanDisplayName,
            'monthly_budget': 0,
          }, onConflict: 'id');
          await _loadProfile(user);
        } on PostgrestException {
          const message =
              'Akun berhasil dibuat, tetapi profil gagal disinkronkan. '
              'Silakan masuk dan atur target budget kembali.';
          _errorMessage = message;
          return message;
        } catch (error) {
          final message = _authRequestError(error, 'menyimpan profil awal');
          _errorMessage = message;
          return message;
        }
      }
      return null;
    } on AuthException catch (error) {
      return _authError(error);
    } catch (error) {
      return _authRequestError(error, 'mendaftarkan akun');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanEmail = email.trim().toLowerCase();
      if (!_isValidEmail(cleanEmail)) {
        return 'Masukkan alamat email yang valid.';
      }
      if (password.isEmpty) return 'Password wajib diisi.';

      final response = await _client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      final user = response.user;
      if (user == null || response.session == null) {
        return 'Sesi login tidak tersedia. Periksa email dan password.';
      }

      _setAuthenticatedUser(user);
      try {
        await _loadProfile(user);
      } on PostgrestException {
        _errorMessage =
            'Login berhasil, tetapi profil gagal dimuat. '
            'Periksa koneksi dan policy RLS.';
      } catch (error) {
        _errorMessage = _authRequestError(error, 'memuat profil');
      }
      return null;
    } on AuthException catch (error) {
      return _authError(error);
    } catch (error) {
      return _authRequestError(error, 'masuk ke akun');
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
    if (cleanDisplayName.isEmpty) return 'Nama panggilan tidak boleh kosong.';
    if (cleanDisplayName.length > 30) {
      return 'Nama panggilan maksimal 30 karakter.';
    }
    if (!_isLoggedIn || _userId.isEmpty) {
      return 'Silakan masuk kembali sebelum mengubah profil.';
    }

    final generation = _authGeneration;
    final userId = _userId;
    final previousAvatarPath = _avatarPath;
    final nextAvatarPath = removeAvatar
        ? null
        : avatarPath ?? previousAvatarPath;
    if (nextAvatarPath != null && nextAvatarPath != previousAvatarPath) {
      if (await _existingAvatarPath(nextAvatarPath) == null) {
        return 'File foto profil tidak ditemukan.';
      }
    }
    if (!_isCurrentUser(generation, userId)) {
      return 'Sesi akun berubah. Profil tidak diperbarui di perangkat ini.';
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final row = await _client
          .from('profiles')
          .update({'full_name': cleanDisplayName})
          .eq('id', userId)
          .select('id')
          .maybeSingle();
      if (!_isCurrentUser(generation, userId)) {
        return 'Sesi akun berubah. Profil tidak diperbarui di perangkat ini.';
      }
      if (row == null) {
        return 'Profil tidak ditemukan atau akses ditolak oleh policy RLS.';
      }

      _displayName = cleanDisplayName;
      final prefs = await SharedPreferences.getInstance();
      if (!_isCurrentUser(generation, userId)) {
        return 'Sesi akun berubah. Profil tidak diperbarui di perangkat ini.';
      }
      final avatarSaved = nextAvatarPath == null
          ? await prefs.remove(_avatarPreferenceKey(userId))
          : await prefs.setString(_avatarPreferenceKey(userId), nextAvatarPath);
      if (!_isCurrentUser(generation, userId)) {
        return 'Sesi akun berubah. Profil tidak diperbarui di perangkat ini.';
      }
      if (!avatarSaved) {
        _errorMessage = 'Nama tersimpan, tetapi foto profil gagal disimpan.';
        return _errorMessage;
      }

      _avatarPath = nextAvatarPath;
      notifyListeners();
    } on PostgrestException {
      return 'Profil gagal disimpan ke Supabase. '
          'Periksa koneksi dan policy RLS.';
    } catch (error) {
      return _authRequestError(error, 'menyimpan profil');
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    if (previousAvatarPath != nextAvatarPath) {
      try {
        await _deleteAvatarIfOwned(previousAvatarPath);
      } on FileSystemException {
        return 'Profil tersimpan, tetapi foto lama gagal dihapus.';
      } on PlatformException {
        return 'Profil tersimpan, tetapi foto lama gagal dihapus.';
      }
    }
    return null;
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

  Future<String?> logout() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _client.auth.signOut();
      _clearAuthenticatedState();
      return null;
    } on AuthException {
      return 'Gagal keluar dari akun. Periksa koneksi lalu coba lagi.';
    } catch (error) {
      return _authRequestError(error, 'keluar dari akun');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _clearAuthenticatedState() {
    _authGeneration++;
    _isLoggedIn = false;
    _userId = '';
    _email = '';
    _username = '';
    _displayName = 'Anak Kos';
    _avatarPath = null;
    _errorMessage = null;
  }

  bool _isCurrentUser(int generation, String userId) {
    return _authGeneration == generation && _isLoggedIn && _userId == userId;
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  String _authError(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'Email atau password salah. Periksa kembali data masukmu.';
    }
    if (message.contains('already registered') ||
        message.contains('user already exists')) {
      return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
    }
    if (message.contains('weak password')) {
      return 'Password minimal 6 karakter.';
    }
    if (message.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Periksa kotak masuk emailmu.';
    }
    if (message.contains('network') || message.contains('socket')) {
      return 'Supabase tidak dapat dihubungi. Periksa koneksi internetmu.';
    }
    return 'Autentikasi gagal. Periksa data dan coba lagi.';
  }

  String _authRequestError(Object error, String action) {
    if (error is PostgrestException && error.code == '42501') {
      return 'Gagal $action: akses ditolak oleh policy keamanan Supabase (RLS).';
    }
    return 'Gagal $action. Periksa koneksi internet dan coba lagi.';
  }
}

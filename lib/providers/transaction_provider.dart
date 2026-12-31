import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kosku_app/config/supabase_config.dart';
import 'package:kosku_app/models/budget_cycle.dart';
import 'package:kosku_app/models/transaction_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TransactionProvider extends ChangeNotifier {
  static const Map<String, String> categoryColors = {
    'Makan': '#0F766E',
    'Kos': '#6366F1',
    'Laundry': '#0284C7',
    'Print': '#F59E0B',
    'Hiburan': '#EC4899',
    'Uang Saku': '#10B981',
    'Lainnya': '#64748B',
  };

  final SupabaseClient _client;
  final List<TransactionModel> _transactions = [];
  late final StreamSubscription<AuthState> _authSubscription;

  bool _isLoading = false;
  bool _isProfileLoaded = false;
  String? _errorMessage;
  String? _userId;
  int _requestGeneration = 0;
  static const _sessionChangedMessage =
      'Sesi akun berubah. Muat ulang data sebelum melanjutkan.';
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  int _monthlyBudget = 0;
  int _allowanceDay = 10;

  TransactionProvider({SupabaseClient? client}) : _client = client ?? supabase {
    _authSubscription = _client.auth.onAuthStateChange.listen(
      (state) {
        final userId = state.session?.user.id;
        if (userId == null) {
          if (_userId != null) clearForLogout();
        } else if (userId != _userId) {
          unawaited(_loadForUser(userId));
        }
      },
      onError: (Object _) {
        _errorMessage = 'Status sesi berubah. Muat ulang data akun.';
        notifyListeners();
      },
    );

    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId != null) unawaited(_loadForUser(currentUserId));
  }

  bool get isLoading => _isLoading;
  bool get isProfileLoaded => _isProfileLoaded;
  String? get errorMessage => _errorMessage;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  int get monthlyBudget => _monthlyBudget;
  bool get hasBudgetTarget => _monthlyBudget > 0;
  int get paydayDay => _allowanceDay;

  List<TransactionModel> get transactions {
    final sorted = List<TransactionModel>.from(_transactions);
    sorted.sort((a, b) => b.date.compareTo(a.date));
    return sorted;
  }

  List<TransactionModel> get filteredTransactions {
    return transactions.where((tx) {
      final matchCategory =
          _selectedCategory == 'Semua' || tx.category == _selectedCategory;
      final query = _searchQuery.trim().toLowerCase();
      final matchQuery =
          query.isEmpty ||
          tx.title.toLowerCase().contains(query) ||
          tx.category.toLowerCase().contains(query) ||
          tx.note.toLowerCase().contains(query);
      return matchCategory && matchQuery;
    }).toList();
  }

  List<TransactionModel> get recentTransactions =>
      transactions.take(5).toList();

  int get totalIncome => _transactions
      .where((tx) => tx.isIncome)
      .fold(0, (sum, tx) => sum + tx.amount);

  int get totalExpense => _transactions
      .where((tx) => !tx.isIncome)
      .fold(0, (sum, tx) => sum + tx.amount);

  BudgetCycle get currentBudgetCycle =>
      BudgetCycle.forDate(date: DateTime.now(), allowanceDay: _allowanceDay);

  List<TransactionModel> get budgetCycleExpenses {
    final cycle = currentBudgetCycle;
    return _transactions
        .where((tx) => !tx.isIncome && cycle.contains(tx.date))
        .toList();
  }

  int get budgetCycleExpenseTotal =>
      budgetCycleExpenses.fold(0, (sum, tx) => sum + tx.amount);

  int get budgetCycleRemaining => _monthlyBudget - budgetCycleExpenseTotal;

  int get balance => totalIncome - totalExpense;

  double get expenseRatio {
    if (_monthlyBudget <= 0) return 0.0;
    return (budgetCycleExpenseTotal / _monthlyBudget).clamp(0.0, 1.0);
  }

  int get expensePercent {
    if (_monthlyBudget <= 0) return 0;
    return ((budgetCycleExpenseTotal / _monthlyBudget) * 100).round();
  }

  int get daysUntilPayday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var nextPayday = DateTime(today.year, today.month, _allowanceDay);
    if (!nextPayday.isAfter(today)) {
      nextPayday = DateTime(today.year, today.month + 1, _allowanceDay);
    }
    final diff = nextPayday.difference(today).inDays;
    return diff < 1 ? 1 : diff;
  }

  int get dailySafeLimit => currentBudgetCycle.dailySpendingLimit(
    targetBudget: _monthlyBudget,
    spent: budgetCycleExpenseTotal,
    daysRemaining: daysUntilPayday,
  );

  String get budgetStatus {
    if (!hasBudgetTarget) return 'Atur Budget';
    if (expensePercent >= 85) return 'Mode Hemat Ketat';
    if (expensePercent >= 60) return 'Mode Siaga';
    return 'Mode Aman';
  }

  String get budgetTip {
    if (!hasBudgetTarget) {
      return 'Atur target budget untuk melihat batas harian.';
    }
    if (expensePercent >= 85) return 'Stop jajan dulu sampai kiriman!';
    if (expensePercent >= 60) return 'Tahan dulu jajan kopi!';
    return 'Pengeluaranmu masih terkendali.';
  }

  Future<void> refresh() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      clearForLogout();
      return;
    }
    await _loadForUser(userId);
  }

  Future<void> _loadForUser(String userId) async {
    final generation = ++_requestGeneration;
    if (_userId != userId) {
      _transactions.clear();
      _monthlyBudget = 0;
      _allowanceDay = 10;
      _isProfileLoaded = false;
      _selectedCategory = 'Semua';
      _searchQuery = '';
    }
    _userId = userId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final profile = await _client
          .from('profiles')
          .select('monthly_budget, allowance_day')
          .eq('id', userId)
          .maybeSingle();
      if (_requestGeneration != generation) return;
      if (profile == null) {
        throw const FormatException('Profil akun tidak ditemukan.');
      }

      final rows = await _client
          .from('transactions')
          .select()
          .eq('user_id', userId)
          .order('transaction_date', ascending: false);
      if (_requestGeneration != generation) return;

      final budget = int.tryParse(profile['monthly_budget'].toString());
      final allowanceDay = int.tryParse(profile['allowance_day'].toString());
      if (budget == null || allowanceDay == null) {
        throw const FormatException('Pengaturan budget akun tidak valid.');
      }

      final transactions = rows
          .map(
            (row) => TransactionModel.fromJson(Map<String, dynamic>.from(row)),
          )
          .toList();

      _monthlyBudget = budget;
      _allowanceDay = allowanceDay;
      _transactions
        ..clear()
        ..addAll(transactions);
      _isProfileLoaded = true;
    } on PostgrestException catch (error) {
      if (_requestGeneration == generation) {
        _errorMessage = _requestError(error, 'memuat data akun');
      }
    } on FormatException catch (error) {
      if (_requestGeneration == generation) {
        _errorMessage = error.message;
      }
    } catch (error) {
      if (_requestGeneration == generation) {
        _errorMessage = _requestError(error, 'memuat data akun');
      }
    } finally {
      if (_requestGeneration == generation) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<String?> updateBudgetSettings({
    required int monthlyBudget,
    required int paydayDay,
  }) async {
    if (monthlyBudget < 0) return 'Budget bulanan tidak boleh kurang dari 0.';
    if (paydayDay < 1 || paydayDay > 28) {
      return 'Tanggal kiriman harus antara 1 sampai 28.';
    }
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 'Sesi login berakhir. Silakan masuk kembali.';
    final generation = _requestGeneration;

    _setBusy(true);
    try {
      final row = await _client
          .from('profiles')
          .update({'monthly_budget': monthlyBudget, 'allowance_day': paydayDay})
          .eq('id', userId)
          .select('id')
          .maybeSingle();
      if (!_isCurrentRequest(generation, userId)) {
        return _sessionChangedMessage;
      }
      if (row == null) {
        return 'Pengaturan budget tidak ditemukan atau akses ditolak.';
      }
      _monthlyBudget = monthlyBudget;
      _allowanceDay = paydayDay;
      _errorMessage = null;
      return null;
    } on PostgrestException catch (error) {
      final message = _requestError(error, 'menyimpan pengaturan budget');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } catch (error) {
      final message = _requestError(error, 'menyimpan pengaturan budget');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } finally {
      if (_isCurrentRequest(generation, userId)) _setBusy(false);
    }
  }

  Future<String?> addTransaction(TransactionModel tx) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 'Sesi login berakhir. Silakan masuk kembali.';
    final generation = _requestGeneration;

    _setBusy(true);
    try {
      final row = await _client
          .from('transactions')
          .insert(tx.toSupabaseJson(userId: userId))
          .select()
          .single();
      if (!_isCurrentRequest(generation, userId)) {
        return _sessionChangedMessage;
      }
      _transactions.add(
        TransactionModel.fromJson(Map<String, dynamic>.from(row)),
      );
      _errorMessage = null;
      return null;
    } on PostgrestException catch (error) {
      final message = _requestError(error, 'menyimpan transaksi');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } catch (error) {
      final message = _requestError(error, 'menyimpan transaksi');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } finally {
      if (_isCurrentRequest(generation, userId)) _setBusy(false);
    }
  }

  Future<String?> updateTransaction(TransactionModel updated) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 'Sesi login berakhir. Silakan masuk kembali.';
    final generation = _requestGeneration;

    _setBusy(true);
    try {
      final row = await _client
          .from('transactions')
          .update(updated.toSupabaseUpdateJson())
          .eq('id', updated.id)
          .eq('user_id', userId)
          .select()
          .maybeSingle();
      if (!_isCurrentRequest(generation, userId)) {
        return _sessionChangedMessage;
      }
      if (row == null) {
        return 'Transaksi tidak ditemukan atau bukan milik akun ini.';
      }
      final saved = TransactionModel.fromJson(Map<String, dynamic>.from(row));
      final index = _transactions.indexWhere((tx) => tx.id == saved.id);
      if (index >= 0) _transactions[index] = saved;
      _errorMessage = null;
      return null;
    } on PostgrestException catch (error) {
      final message = _requestError(error, 'memperbarui transaksi');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } catch (error) {
      final message = _requestError(error, 'memperbarui transaksi');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } finally {
      if (_isCurrentRequest(generation, userId)) _setBusy(false);
    }
  }

  Future<String?> deleteTransaction(String id) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 'Sesi login berakhir. Silakan masuk kembali.';
    final generation = _requestGeneration;

    final index = _transactions.indexWhere((tx) => tx.id == id);
    if (index < 0) {
      return 'Transaksi tidak ditemukan atau bukan milik akun ini.';
    }
    final removed = _transactions.removeAt(index);
    _setBusy(true);
    try {
      final deleted = await _client
          .from('transactions')
          .delete()
          .eq('id', id)
          .eq('user_id', userId)
          .select('id');
      if (deleted.isEmpty) {
        _restoreTransaction(generation, userId, index, removed);
        return 'Transaksi tidak ditemukan atau bukan milik akun ini.';
      }
      if (!_isCurrentRequest(generation, userId)) {
        return _sessionChangedMessage;
      }
      _errorMessage = null;
      return null;
    } on PostgrestException catch (error) {
      _restoreTransaction(generation, userId, index, removed);
      final message = _requestError(error, 'menghapus transaksi');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } catch (error) {
      _restoreTransaction(generation, userId, index, removed);
      final message = _requestError(error, 'menghapus transaksi');
      if (_isCurrentRequest(generation, userId)) _errorMessage = message;
      return message;
    } finally {
      if (_isCurrentRequest(generation, userId)) _setBusy(false);
    }
  }

  void _restoreTransaction(
    int generation,
    String userId,
    int index,
    TransactionModel transaction,
  ) {
    if (!_isCurrentRequest(generation, userId) ||
        _transactions.any((item) => item.id == transaction.id)) {
      return;
    }
    final insertAt = index < _transactions.length
        ? index
        : _transactions.length;
    _transactions.insert(insertAt, transaction);
  }

  bool _isCurrentRequest(int generation, String userId) {
    return _requestGeneration == generation && _userId == userId;
  }

  void clearForLogout() {
    _requestGeneration++;
    _userId = null;
    _transactions.clear();
    _monthlyBudget = 0;
    _allowanceDay = 10;
    _isProfileLoaded = false;
    _isLoading = false;
    _errorMessage = null;
    _selectedCategory = 'Semua';
    _searchQuery = '';
    notifyListeners();
  }

  void _setBusy(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  String _requestError(Object error, String action) {
    if (error is PostgrestException && error.code == '42501') {
      return 'Gagal $action: akses ditolak oleh policy keamanan Supabase (RLS).';
    }
    if (error is PostgrestException && error.code == '23514') {
      return 'Gagal $action: data tidak memenuhi aturan tabel.';
    }
    return 'Gagal $action. Periksa koneksi internet dan coba lagi.';
  }

  @override
  void dispose() {
    unawaited(_authSubscription.cancel());
    super.dispose();
  }
}

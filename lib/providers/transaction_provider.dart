import 'package:flutter/material.dart';
import 'package:kosku_app/models/transaction_model.dart';

class TransactionProvider extends ChangeNotifier {
  /// Daftar kategori default dan warna labelnya untuk chip filter & form.
  static const Map<String, String> categoryColors = {
    'Makan': '#0F766E',
    'Kos': '#6366F1',
    'Laundry': '#0284C7',
    'Print': '#F59E0B',
    'Hiburan': '#EC4899',
    'Uang Saku': '#10B981',
    'Lainnya': '#64748B',
  };

  // Data awal sementara di memori (nanti diganti GET dari MockAPI via dio)
  final List<TransactionModel> _transactions = [
    TransactionModel(
      id: '1',
      title: 'Warteg Bu Ani',
      type: 'pengeluaran',
      amount: 18000,
      category: 'Makan',
      colorHex: '#0F766E',
      date: DateTime(2026, 12, 22, 12, 30),
      note: 'Nasi, ayam goreng, orek tempe',
    ),
    TransactionModel(
      id: '2',
      title: 'Laundry Kiloan',
      type: 'pengeluaran',
      amount: 25000,
      category: 'Laundry',
      colorHex: '#0284C7',
      date: DateTime(2026, 12, 21, 16, 45),
      note: 'Cuci setrika 5 kg',
    ),
    TransactionModel(
      id: '3',
      title: 'Print Makalah',
      type: 'pengeluaran',
      amount: 12000,
      category: 'Print',
      colorHex: '#F59E0B',
      date: DateTime(2026, 12, 20, 10, 15),
      note: 'Print tugas Pemrograman IV 15 halaman',
    ),
    TransactionModel(
      id: '4',
      title: 'Kiriman Tambahan',
      type: 'pemasukan',
      amount: 200000,
      category: 'Uang Saku',
      colorHex: '#10B981',
      date: DateTime(2026, 12, 15, 8, 0),
      note: 'Transfer tambahan buat keperluan tugas',
    ),
    TransactionModel(
      id: '5',
      title: 'Bayar Kos Desember',
      type: 'pengeluaran',
      amount: 1025000,
      category: 'Kos',
      colorHex: '#6366F1',
      date: DateTime(2026, 12, 5, 9, 0),
      note: 'Sewa kamar termasuk listrik & WiFi',
    ),
    TransactionModel(
      id: '6',
      title: 'Uang Saku Bulanan',
      type: 'pemasukan',
      amount: 1300000,
      category: 'Uang Saku',
      colorHex: '#0F766E',
      date: DateTime(2026, 12, 1, 7, 30),
      note: 'Kiriman rutin awal bulan',
    ),
  ];

  // State UI (loading, error, filter, & pencarian)
  bool _isLoading = false;
  String? _errorMessage;
  String _selectedCategory = 'Semua';
  String _searchQuery = '';

  // Pengaturan budget & tanggal gajian/kiriman
  int _monthlyBudget = 1500000;
  int _paydayDay = 10; // Tanggal kiriman tiap bulan (1 - 28)

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  int get monthlyBudget => _monthlyBudget;
  int get paydayDay => _paydayDay;

  /// Semua transaksi diurutkan dari yang terbaru.
  List<TransactionModel> get transactions {
    final sorted = List<TransactionModel>.from(_transactions);
    sorted.sort((a, b) => b.date.compareTo(a.date));
    return sorted;
  }

  /// Transaksi yang sudah difilter kategori & kata kunci pencarian.
  List<TransactionModel> get filteredTransactions {
    return transactions.where((tx) {
      final matchCategory =
          _selectedCategory == 'Semua' || tx.category == _selectedCategory;
      final query = _searchQuery.trim().toLowerCase();
      final matchQuery = query.isEmpty ||
          tx.title.toLowerCase().contains(query) ||
          tx.category.toLowerCase().contains(query) ||
          tx.note.toLowerCase().contains(query);
      return matchCategory && matchQuery;
    }).toList();
  }

  /// 5 transaksi terbaru untuk ditampilkan di Beranda.
  List<TransactionModel> get recentTransactions => transactions.take(5).toList();

  int get totalIncome => _transactions
      .where((tx) => tx.isIncome)
      .fold(0, (sum, tx) => sum + tx.amount);

  int get totalExpense => _transactions
      .where((tx) => !tx.isIncome)
      .fold(0, (sum, tx) => sum + tx.amount);

  int get balance => totalIncome - totalExpense;

  /// Rasio anggaran terpakai (0.0 sampai 1.0) untuk ProgressBar.
  double get expenseRatio {
    if (_monthlyBudget <= 0) return 0.0;
    return (totalExpense / _monthlyBudget).clamp(0.0, 1.0);
  }

  int get expensePercent {
    if (_monthlyBudget <= 0) return 0;
    return ((totalExpense / _monthlyBudget) * 100).round();
  }

  /// Sisa hari menuju tanggal kiriman berikutnya.
  int get daysUntilPayday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var nextPayday = DateTime(today.year, today.month, _paydayDay);
    if (!nextPayday.isAfter(today)) {
      nextPayday = DateTime(today.year, today.month + 1, _paydayDay);
    }
    final diff = nextPayday.difference(today).inDays;
    return diff < 1 ? 1 : diff;
  }

  /// Batas aman pengeluaran per hari berdasarkan sisa saldo.
  int get dailySafeLimit {
    final remaining = balance < 0 ? 0 : balance;
    return remaining ~/ daysUntilPayday;
  }

  String get budgetStatus {
    if (expensePercent >= 85) return 'Mode Hemat Ketat';
    if (expensePercent >= 60) return 'Mode Siaga';
    return 'Mode Aman';
  }

  String get budgetTip {
    if (expensePercent >= 85) return 'Stop jajan dulu sampai kiriman!';
    if (expensePercent >= 60) return 'Tahan dulu jajan kopi!';
    return 'Pengeluaranmu masih terkendali.';
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void updateBudgetSettings({
    required int monthlyBudget,
    required int paydayDay,
  }) {
    _monthlyBudget = monthlyBudget;
    _paydayDay = paydayDay.clamp(1, 28);
    notifyListeners();
  }

  // Nanti diganti request POST ke MockAPI via dio
  Future<void> addTransaction(TransactionModel tx) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final newTx = tx.id.isEmpty
        ? tx.copyWith(id: DateTime.now().millisecondsSinceEpoch.toString())
        : tx;
    _transactions.add(newTx);

    _isLoading = false;
    notifyListeners();
  }

  // Nanti diganti request PUT ke MockAPI via dio
  Future<void> updateTransaction(TransactionModel updated) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final index = _transactions.indexWhere((tx) => tx.id == updated.id);
    if (index != -1) {
      _transactions[index] = updated;
    }

    _isLoading = false;
    notifyListeners();
  }

  // Nanti diganti request DELETE ke MockAPI via dio
  Future<void> deleteTransaction(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _transactions.removeWhere((tx) => tx.id == id);

    _isLoading = false;
    notifyListeners();
  }
}
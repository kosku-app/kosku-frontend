import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_app/config/supabase_config.dart';
import 'package:kosku_app/models/transaction_model.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  });

  test(
    'login and registration reject invalid email before network requests',
    () async {
      final auth = AuthProvider();

      expect(
        await auth.login(email: 'bukan-email', password: 'rahasia'),
        'Masukkan alamat email yang valid.',
      );
      expect(
        await auth.register(
          email: 'bukan-email',
          username: 'anak_kos',
          password: 'rahasia',
        ),
        'Masukkan alamat email yang valid.',
      );
      expect(auth.isLoggedIn, isFalse);
    },
  );

  test(
    'profile validation rejects empty display names when signed out',
    () async {
      final auth = AuthProvider();

      expect(
        await auth.updateProfile(displayName: '  '),
        'Nama panggilan tidak boleh kosong.',
      );
      expect(auth.displayName, 'Anak Kos');
    },
  );

  test('signed-out transaction provider has no sample account data', () {
    final transactions = TransactionProvider();

    expect(transactions.transactions, isEmpty);
    expect(transactions.monthlyBudget, 0);
    expect(transactions.hasBudgetTarget, isFalse);
    expect(transactions.budgetStatus, 'Atur Budget');

    transactions.dispose();
  });

  test('budget settings enforce the Supabase profile constraints', () async {
    final transactions = TransactionProvider();

    expect(
      await transactions.updateBudgetSettings(monthlyBudget: -1, paydayDay: 10),
      'Budget bulanan tidak boleh kurang dari 0.',
    );
    expect(
      await transactions.updateBudgetSettings(monthlyBudget: 0, paydayDay: 29),
      'Tanggal kiriman harus antara 1 sampai 28.',
    );

    transactions.dispose();
  });

  test('Supabase income and expense map to local transaction types', () {
    final income = TransactionModel.fromJson({
      'id': 'income-id',
      'title': 'Uang Saku',
      'amount': 1300000,
      'type': 'income',
      'category': 'Uang Saku',
      'note': '',
      'transaction_date': '2026-12-01',
      'color_hex': '#10B981',
      'receipt_path': '',
    });
    final expense = TransactionModel.fromJson({
      'id': 'expense-id',
      'title': 'Makan',
      'amount': 25000,
      'type': 'expense',
      'category': 'Makan',
      'note': '',
      'transaction_date': '2026-12-02',
      'color_hex': '#0F766E',
      'receipt_path': '',
    });

    expect(income.type, 'pemasukan');
    expect(income.databaseType, 'income');
    expect(expense.type, 'pengeluaran');
    expect(expense.databaseType, 'expense');
    expect(
      income.toSupabaseJson(userId: 'user-id'),
      containsPair('transaction_date', '2026-12-01'),
    );
    expect(
      income.toSupabaseJson(userId: 'user-id').values,
      isNot(contains(null)),
    );
  });

  test('unknown Supabase transaction types are rejected', () {
    expect(
      () => TransactionModel.fromJson({
        'id': 'bad-id',
        'title': 'Unknown',
        'amount': 1,
        'type': 'credit',
        'category': 'Lainnya',
        'transaction_date': '2026-12-01',
      }),
      throwsFormatException,
    );
  });
}

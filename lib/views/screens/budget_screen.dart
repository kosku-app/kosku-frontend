import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:provider/provider.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _budgetController;
  late final TextEditingController _paydayController;

  static const List<int> _quickBudgets = [
    1000000,
    1500000,
    2000000,
    2500000,
  ];

  final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    final provider = context.read<TransactionProvider>();
    _budgetController = TextEditingController(
      text: provider.monthlyBudget.toString(),
    );
    _paydayController = TextEditingController(
      text: provider.paydayDay.toString(),
    );
  }

  @override
  void dispose() {
    _budgetController.dispose();
    _paydayController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) => _rupiahFormat.format(amount);

  Color _parseHexColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value != null ? Color(value) : const Color(0xFF0F766E);
  }

  Color _statusColor(int percent, ColorScheme scheme) {
    if (percent >= 85) return Colors.red.shade600;
    if (percent >= 60) return Colors.orange.shade700;
    return scheme.primary;
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Makan':
        return Icons.restaurant_rounded;
      case 'Kos':
        return Icons.home_rounded;
      case 'Laundry':
        return Icons.local_laundry_service_rounded;
      case 'Print':
        return Icons.print_rounded;
      case 'Hiburan':
        return Icons.movie_rounded;
      case 'Uang Saku':
        return Icons.account_balance_wallet_rounded;
      case 'Lainnya':
        return Icons.more_horiz_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  void _saveBudgetSettings() {
    if (!_formKey.currentState!.validate()) return;

    final monthlyBudget = int.parse(_budgetController.text.trim());
    final paydayDay = int.parse(_paydayController.text.trim());

    context.read<TransactionProvider>().updateBudgetSettings(
          monthlyBudget: monthlyBudget,
          paydayDay: paydayDay,
        );

    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Budget ${_formatRupiah(monthlyBudget)} & tgl kiriman $paydayDay tersimpan!',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Budget Bulanan'),
        centerTitle: false,
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, _) {
          final remainingBudget = provider.monthlyBudget - provider.totalExpense;
          final isOverBudget = remainingBudget < 0;
          final statusColor = _statusColor(provider.expensePercent, scheme);

          // Hitung rincian pengeluaran per kategori
          final expenses =
              provider.transactions.where((tx) => !tx.isIncome).toList();
          final Map<String, int> categoryTotals = {
            for (final key in TransactionProvider.categoryColors.keys)
              if (key != 'Uang Saku') key: 0,
          };
          categoryTotals.putIfAbsent('Lainnya', () => 0);
          final Map<String, int> categoryCounts = {
            for (final key in categoryTotals.keys) key: 0,
          };
          for (final tx in expenses) {
            final key = categoryTotals.containsKey(tx.category)
                ? tx.category
                : 'Lainnya';
            categoryTotals[key] = (categoryTotals[key] ?? 0) + tx.amount;
            categoryCounts[key] = (categoryCounts[key] ?? 0) + 1;
          }
          final sortedCategories = categoryTotals.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Kartu Ringkasan Anggaran
                _buildSummaryCard(
                  theme: theme,
                  scheme: scheme,
                  provider: provider,
                  remainingBudget: remainingBudget,
                  isOverBudget: isOverBudget,
                  statusColor: statusColor,
                ),
                const SizedBox(height: 16),

                // 2. Kartu Mode Tanggal Tua (Sisa Hari & Batas Harian)
                Row(
                  children: [
                    Expanded(
                      child: _buildStatMiniCard(
                        theme: theme,
                        scheme: scheme,
                        icon: Icons.calendar_today_rounded,
                        iconColor: scheme.primary,
                        label: 'Menuju Tgl ${provider.paydayDay}',
                        value: '${provider.daysUntilPayday} hari lagi',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatMiniCard(
                        theme: theme,
                        scheme: scheme,
                        icon: Icons.savings_rounded,
                        iconColor: statusColor,
                        label: 'Batas Aman / Hari',
                        value: _formatRupiah(provider.dailySafeLimit),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. Form Pengaturan Budget & Tanggal Kiriman (dengan Validasi)
                _buildBudgetFormCard(theme: theme, scheme: scheme),
                const SizedBox(height: 20),

                // 4. Rincian Pengeluaran per Kategori
                Text(
                  'Pengeluaran per Kategori',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                if (expenses.isEmpty)
                  _buildEmptyCategoryCard(theme: theme, scheme: scheme)
                else
                  ...sortedCategories.map((entry) {
                    final ratio = provider.totalExpense > 0
                        ? (entry.value / provider.totalExpense).clamp(0.0, 1.0)
                        : 0.0;
                    final percent = (ratio * 100).round();
                    final hex = TransactionProvider.categoryColors[entry.key] ??
                        '#64748B';
                    final catColor = _parseHexColor(hex);

                    return _buildCategoryItem(
                      theme: theme,
                      scheme: scheme,
                      category: entry.key,
                      amount: entry.value,
                      count: categoryCounts[entry.key] ?? 0,
                      ratio: ratio,
                      percent: percent,
                      color: catColor,
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard({
    required ThemeData theme,
    required ColorScheme scheme,
    required TransactionProvider provider,
    required int remainingBudget,
    required bool isOverBudget,
    required Color statusColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shield_rounded, size: 16, color: statusColor),
                    const SizedBox(width: 6),
                    Text(
                      provider.budgetStatus,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '${provider.expensePercent}% terpakai',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            isOverBudget ? 'Melebihi Budget' : 'Sisa Budget Bulan Ini',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isOverBudget
                ? '-${_formatRupiah(remainingBudget.abs())}'
                : _formatRupiah(remainingBudget),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: isOverBudget ? Colors.red.shade600 : scheme.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: provider.expenseRatio),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  backgroundColor: scheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Terpakai: ${_formatRupiah(provider.totalExpense)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                'Target: ${_formatRupiah(provider.monthlyBudget)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline_rounded,
                    size: 18, color: statusColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    provider.budgetTip,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatMiniCard({
    required ThemeData theme,
    required ColorScheme scheme,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(height: 10),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetFormCard({
    required ThemeData theme,
    required ColorScheme scheme,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Atur Target Budget',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _budgetController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Target Budget Bulanan',
                prefixText: 'Rp ',
                hintText: 'Contoh: 1500000',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return 'Target budget wajib diisi';
                }
                final parsed = int.tryParse(text);
                if (parsed == null) {
                  return 'Masukkan format angka yang valid';
                }
                if (parsed < 50000) {
                  return 'Minimal target budget Rp 50.000';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickBudgets.map((nominal) {
                final label = '${(nominal / 1000000).toStringAsFixed(nominal % 1000000 == 0 ? 0 : 1)} jt';
                return ActionChip(
                  label: Text('Rp $label'),
                  onPressed: () {
                    setState(() {
                      _budgetController.text = nominal.toString();
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _paydayController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              decoration: InputDecoration(
                labelText: 'Tanggal Kiriman Tiap Bulan (1 - 28)',
                hintText: 'Contoh: 10',
                prefixIcon: const Icon(Icons.event_repeat_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return 'Tanggal kiriman wajib diisi';
                }
                final day = int.tryParse(text);
                if (day == null || day < 1 || day > 28) {
                  return 'Masukkan tanggal antara 1 sampai 28';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: _saveBudgetSettings,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Simpan Pengaturan Budget'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCategoryCard({
    required ThemeData theme,
    required ColorScheme scheme,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.pie_chart_outline_rounded,
            size: 44,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            'Belum ada pengeluaran tercatat',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Catat transaksi pengeluaran dulu untuk melihat rincian per kategori.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem({
    required ThemeData theme,
    required ColorScheme scheme,
    required String category,
    required int amount,
    required int count,
    required double ratio,
    required int percent,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_categoryIcon(category), color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$count transaksi • $percent%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _formatRupiah(amount),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kosku_app/core/formatters/thousands_separator_input_formatter.dart';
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
  late final TransactionProvider _provider;
  bool _settingsInitialized = false;
  bool _isSaving = false;

  static const List<int> _quickBudgets = [1000000, 1500000, 2000000, 2500000];

  final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _provider = context.read<TransactionProvider>();
    _budgetController = TextEditingController(
      text: _formatBudgetInput(_provider.monthlyBudget),
    );
    _paydayController = TextEditingController(
      text: _provider.paydayDay.toString(),
    );
    _provider.addListener(_syncSettingsFromProfile);
    _syncSettingsFromProfile();
  }

  void _syncSettingsFromProfile() {
    if (_settingsInitialized || !_provider.isProfileLoaded) return;
    _budgetController.text = _formatBudgetInput(_provider.monthlyBudget);
    _paydayController.text = _provider.paydayDay.toString();
    _settingsInitialized = true;
  }

  @override
  void dispose() {
    _provider.removeListener(_syncSettingsFromProfile);
    _budgetController.dispose();
    _paydayController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) => _rupiahFormat.format(amount);

  String _formatBudgetInput(int amount) =>
      NumberFormat.decimalPattern('id_ID').format(amount);

  int? _parseBudgetInput(String value) =>
      int.tryParse(value.replaceAll('.', '').trim());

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

  Future<void> _saveBudgetSettings() async {
    if (!_formKey.currentState!.validate()) return;

    final monthlyBudget = _parseBudgetInput(_budgetController.text)!;
    final paydayDay = int.parse(_paydayController.text.trim());
    setState(() => _isSaving = true);

    final error = await _provider.updateBudgetSettings(
      monthlyBudget: monthlyBudget,
      paydayDay: paydayDay,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(error), behavior: SnackBarBehavior.floating),
        );
      return;
    }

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
          if (!provider.isProfileLoaded) {
            return Center(
              child: provider.isLoading
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            provider.errorMessage ??
                                'Data profil belum tersedia.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: provider.refresh,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
            );
          }

          final remainingBudget = provider.budgetCycleRemaining;
          final isOverBudget = remainingBudget < 0;
          final statusColor = _statusColor(provider.expensePercent, scheme);

          // Hitung rincian pengeluaran per kategori
          final expenses = provider.budgetCycleExpenses;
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
                if (provider.errorMessage != null) ...[
                  _buildRequestError(provider),
                  const SizedBox(height: 12),
                ],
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
                        label: 'Batas Budget / Hari',
                        value: provider.hasBudgetTarget
                            ? _formatRupiah(provider.dailySafeLimit)
                            : 'Belum diatur',
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
                  child: Text(
                    'Batas harian = sisa budget siklus dibagi sisa hari menuju kiriman. Sesuaikan juga dengan uang yang tersedia.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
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
                    final ratio = provider.budgetCycleExpenseTotal > 0
                        ? (entry.value / provider.budgetCycleExpenseTotal)
                              .clamp(0.0, 1.0)
                        : 0.0;
                    final percent = (ratio * 100).round();
                    final hex =
                        TransactionProvider.categoryColors[entry.key] ??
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

  Widget _buildRequestError(TransactionProvider provider) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              provider.errorMessage!,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: provider.refresh,
            icon: Icon(Icons.refresh_rounded, color: scheme.onErrorContainer),
          ),
        ],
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
    final hasBudgetTarget = provider.hasBudgetTarget;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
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
                hasBudgetTarget
                    ? '${provider.expensePercent}% terpakai'
                    : 'Belum diatur',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Siklus kiriman: '
            '${DateFormat('d MMM yyyy', 'id_ID').format(provider.currentBudgetCycle.startDate)}'
            ' – '
            '${DateFormat('d MMM yyyy', 'id_ID').format(provider.currentBudgetCycle.endDate)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isOverBudget
                ? 'Melebihi Budget Siklus'
                : hasBudgetTarget
                ? 'Sisa Budget Siklus Ini'
                : 'Target budget belum diatur',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            !hasBudgetTarget
                ? 'Atur target budget di bagian bawah'
                : isOverBudget
                ? '-${_formatRupiah(remainingBudget.abs())}'
                : _formatRupiah(remainingBudget),
            style:
                (hasBudgetTarget
                        ? theme.textTheme.headlineSmall
                        : theme.textTheme.bodyLarge)
                    ?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isOverBudget
                          ? Colors.red.shade600
                          : hasBudgetTarget
                          ? scheme.onSurface
                          : scheme.primary,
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
                'Terpakai: ${_formatRupiah(provider.budgetCycleExpenseTotal)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                'Target: ${hasBudgetTarget ? _formatRupiah(provider.monthlyBudget) : 'Belum diatur'}',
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
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: statusColor,
                ),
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
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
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
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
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
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              decoration: InputDecoration(
                labelText: 'Target Budget Bulanan',
                prefixText: 'Rp ',
                hintText: 'Contoh: 1.500.000',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return 'Target budget wajib diisi';
                }
                final parsed = _parseBudgetInput(text);
                if (parsed == null) {
                  return 'Masukkan format angka yang valid';
                }
                if (parsed < 0) {
                  return 'Target budget tidak boleh kurang dari Rp 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickBudgets.map((nominal) {
                final label =
                    '${(nominal / 1000000).toStringAsFixed(nominal % 1000000 == 0 ? 0 : 1)} jt';
                return ActionChip(
                  label: Text('Rp $label'),
                  onPressed: () {
                    setState(() {
                      _budgetController.text = _formatBudgetInput(nominal);
                      _budgetController.selection = TextSelection.collapsed(
                        offset: _budgetController.text.length,
                      );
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
                onPressed: _isSaving ? null : _saveBudgetSettings,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  _isSaving ? 'Menyimpan...' : 'Simpan Pengaturan Budget',
                ),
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
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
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

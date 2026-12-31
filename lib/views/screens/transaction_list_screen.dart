import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kosku_app/core/theme/app_theme.dart';
import 'package:kosku_app/models/transaction_model.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:kosku_app/views/screens/transaction_form_screen.dart';
import 'package:provider/provider.dart';

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({super.key});

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<TransactionProvider>().searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount.abs());
  }

  String _formatShortDate(DateTime date) {
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  String _formatFullDate(DateTime date) {
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);
  }

  Color _parseHexColor(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    final fullHex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    final value = int.tryParse(fullHex, radix: 16);
    if (value == null) return const Color(0xFF0F766E);
    return Color(value);
  }

  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'makan':
        return Icons.restaurant_rounded;
      case 'kos':
        return Icons.home_work_rounded;
      case 'laundry':
        return Icons.local_laundry_service_rounded;
      case 'print':
        return Icons.print_rounded;
      case 'hiburan':
        return Icons.movie_outlined;
      case 'uang saku':
      case 'pemasukan':
        return Icons.payments_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  Future<bool> _confirmDeleteDialog(
    BuildContext context,
    TransactionModel tx,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus Transaksi?'),
          content: Text(
            'Transaksi "${tx.title}" sebesar ${_formatRupiah(tx.amount)} akan dihapus permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    return result == true;
  }

  void _openTransactionDetail(BuildContext context, TransactionModel tx) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark
        ? const Color(0xFFF8FAFC)
        : const Color(0xFF0F172A);
    final mutedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE2E8F0);
    final catColor = _parseHexColor(tx.colorHex);
    final isIncome = tx.isIncome;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        _iconForCategory(tx.category),
                        color: catColor,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.title,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${tx.category} • ${isIncome ? 'Pemasukan' : 'Pengeluaran'}',
                            style: TextStyle(fontSize: 12.5, color: mutedText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color:
                        (isIncome
                                ? AppTheme.incomeColor
                                : AppTheme.expenseColor)
                            .withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Nominal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: mutedText,
                        ),
                      ),
                      Text(
                        '${isIncome ? '+' : '-'}${_formatRupiah(tx.amount)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: isIncome
                              ? AppTheme.incomeColor
                              : AppTheme.expenseColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildDetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Tanggal',
                  value: _formatFullDate(tx.date),
                  primaryText: primaryText,
                  mutedText: mutedText,
                ),
                if (tx.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _buildDetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Catatan',
                    value: tx.note.trim(),
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.error,
                          side: BorderSide(color: colorScheme.error),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          Navigator.of(sheetContext).pop();
                          final confirmed = await _confirmDeleteDialog(
                            context,
                            tx,
                          );
                          if (!confirmed || !context.mounted) return;
                          final provider = context.read<TransactionProvider>();
                          final error = await provider.deleteTransaction(tx.id);
                          if (!context.mounted) return;
                          if (error != null) await provider.refresh();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(error ?? '"${tx.title}" dihapus.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Hapus'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  TransactionFormScreen(transaction: tx),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: mutedText),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11.5, color: mutedText)),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: primaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE2E8F0);
    final primaryText = isDark
        ? const Color(0xFFF8FAFC)
        : const Color(0xFF0F172A);
    final mutedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    final categories = <String>[
      'Semua',
      ...TransactionProvider.categoryColors.keys,
    ];
    final filtered = txProvider.filteredTransactions;
    final hasActiveFilter =
        txProvider.selectedCategory != 'Semua' ||
        txProvider.searchQuery.trim().isNotEmpty;

    final filteredIncome = filtered
        .where((tx) => tx.isIncome)
        .fold(0, (sum, tx) => sum + tx.amount);
    final filteredExpense = filtered
        .where((tx) => !tx.isIncome)
        .fold(0, (sum, tx) => sum + tx.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header + Search + Filter Kategori
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Riwayat Transaksi',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${filtered.length} data',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Kolom Pencarian
              TextField(
                controller: _searchController,
                onChanged: txProvider.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Cari judul, kategori, atau catatan...',
                  hintStyle: TextStyle(fontSize: 13.5, color: mutedText),
                  prefixIcon: Icon(Icons.search_rounded, color: mutedText),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            txProvider.setSearchQuery('');
                          },
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                  filled: true,
                  fillColor: cardColor,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: colorScheme.primary,
                      width: 1.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Chip Filter Kategori
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final selected = txProvider.selectedCategory == cat;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      selectedColor: colorScheme.primary,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected ? Colors.white : primaryText,
                      ),
                      side: BorderSide(
                        color: selected ? colorScheme.primary : borderColor,
                      ),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => txProvider.setSelectedCategory(cat),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Ringkasan Pemasukan & Pengeluaran dari list yang tampil
              Row(
                children: [
                  Expanded(
                    child: _buildMiniSummary(
                      label: 'Masuk',
                      value: '+${_formatRupiah(filteredIncome)}',
                      color: AppTheme.incomeColor,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      mutedText: mutedText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMiniSummary(
                      label: 'Keluar',
                      value: '-${_formatRupiah(filteredExpense)}',
                      color: AppTheme.expenseColor,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      mutedText: mutedText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Daftar Transaksi
        Expanded(
          child: _buildBodyContent(
            context: context,
            txProvider: txProvider,
            filtered: filtered,
            hasActiveFilter: hasActiveFilter,
            cardColor: cardColor,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniSummary({
    required String label,
    required String value,
    required Color color,
    required Color cardColor,
    required Color borderColor,
    required Color mutedText,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: mutedText)),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent({
    required BuildContext context,
    required TransactionProvider txProvider,
    required List<TransactionModel> filtered,
    required bool hasActiveFilter,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    if (txProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (txProvider.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 10),
              Text(
                txProvider.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: primaryText),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: txProvider.refresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasActiveFilter
                    ? Icons.search_off_rounded
                    : Icons.inbox_outlined,
                size: 52,
                color: mutedText,
              ),
              const SizedBox(height: 12),
              Text(
                hasActiveFilter
                    ? 'Transaksi tidak ditemukan'
                    : 'Belum ada transaksi tercatat',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                hasActiveFilter
                    ? 'Coba ubah kata kunci atau pilih kategori lain.'
                    : 'Tekan tombol + di pojok kanan bawah untuk mulai mencatat.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: mutedText),
              ),
              if (hasActiveFilter) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    _searchController.clear();
                    txProvider.setSearchQuery('');
                    txProvider.setSelectedCategory('Semua');
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reset Filter'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await txProvider.refresh();
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: filtered.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Ketuk kartu untuk detail/edit • Geser kiri untuk hapus',
                style: TextStyle(fontSize: 11, color: mutedText),
              ),
            );
          }

          final tx = filtered[index - 1];
          final isIncome = tx.isIncome;
          final catColor = _parseHexColor(tx.colorHex);

          return Dismissible(
            key: ValueKey('tx_${tx.id}'),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) => _confirmDeleteDialog(context, tx),
            onDismissed: (_) async {
              final error = await txProvider.deleteTransaction(tx.id);
              if (!context.mounted) return;
              if (error != null) await txProvider.refresh();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(error ?? '"${tx.title}" dihapus.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            background: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.only(right: 20),
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.delete_outline_rounded, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'Hapus',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _openTransactionDetail(context, tx),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _iconForCategory(tx.category),
                        color: catColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${tx.category} • ${_formatShortDate(tx.date)}',
                            style: TextStyle(fontSize: 12, color: mutedText),
                          ),
                          if (tx.note.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              tx.note.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: mutedText.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${isIncome ? '+' : '-'}${_formatRupiah(tx.amount)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isIncome
                            ? AppTheme.incomeColor
                            : AppTheme.expenseColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kosku_app/core/theme/app_theme.dart';
import 'package:kosku_app/models/transaction_model.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/providers/theme_provider.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:kosku_app/views/screens/budget_screen.dart';
import 'package:kosku_app/views/screens/login_screen.dart';
import 'package:kosku_app/views/screens/profile_screen.dart';
import 'package:kosku_app/views/screens/transaction_form_screen.dart';
import 'package:kosku_app/views/screens/transaction_list_screen.dart';
import 'package:kosku_app/views/widgets/edit_profile_sheet.dart';
import 'package:kosku_app/views/widgets/theme_sheet.dart';
import 'package:kosku_app/views/widgets/user_avatar.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  String _formatRupiah(int amount, {bool showNegativeSign = false}) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final formatted = formatter.format(amount.abs());
    if (showNegativeSign && amount < 0) return '-$formatted';
    return formatted;
  }

  String _formatShortDate(DateTime date) {
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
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
      case 'lainnya':
        return Icons.more_horiz_rounded;
      case 'uang saku':
      case 'pemasukan':
        return Icons.payments_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.logout_rounded, size: 22),
              SizedBox(width: 8),
              Text('Keluar Akun?'),
            ],
          ),
          content: const Text(
            'Sesi login kamu akan dihapus. Kamu perlu masuk kembali untuk mengakses Budgetin.',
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
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !context.mounted) return;

    final error = await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    context.read<TransactionProvider>().clearForLogout();

    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
      (route) => false,
    );
  }

  void _openThemeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false, // supaya geser kotak warna tidak menutup sheet
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const ThemeSheet(),
    );
  }

  Widget _buildAnimatedRupiah({
    required int value,
    required TextStyle style,
    String suffix = '',
    bool showNegativeSign = false,
    Duration duration = const Duration(milliseconds: 900),
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        final formatted = _formatRupiah(
          animatedValue.round(),
          showNegativeSign: showNegativeSign,
        );
        return Text('$formatted$suffix', style: style);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final txProvider = context.watch<TransactionProvider>();
    final authProvider = context.watch<AuthProvider>();

    final seedColor = themeProvider.seedColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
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

    final navIconColor = seedColor.computeLuminance() > 0.62
        ? const Color(0xFF0F172A)
        : Colors.white;

    return Scaffold(
      extendBody: true, // cekungan curved bar menyatu dengan latar
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _selectedIndex == 0
              ? _buildDashboardBody(
                  key: const ValueKey('tab_home'),
                  context: context,
                  themeProvider: themeProvider,
                  txProvider: txProvider,
                  authProvider: authProvider,
                  seedColor: seedColor,
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  primaryText: primaryText,
                  mutedText: mutedText,
                )
              : _selectedIndex == 1
              ? const TransactionListScreen(key: ValueKey('tab_transactions'))
              : _selectedIndex == 2
              ? const BudgetScreen(key: ValueKey('tab_budget'))
              : const ProfileScreen(key: ValueKey('tab_profile')),
        ),
      ),
      floatingActionButton: _selectedIndex <= 1
          ? Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FloatingActionButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TransactionFormScreen(),
                    ),
                  );
                },
                backgroundColor: seedColor,
                foregroundColor: navIconColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.add_rounded, size: 28),
              ),
            )
          : null,
      bottomNavigationBar: CurvedNavigationBar(
        index: _selectedIndex,
        height: 60, // batas maksimal bawaan package ini 75
        color: seedColor,
        buttonBackgroundColor: seedColor,
        backgroundColor: Colors.transparent,
        animationCurve: Curves.easeInOutCubic,
        animationDuration: const Duration(milliseconds: 450),
        items: [
          Icon(
            _selectedIndex == 0 ? Icons.home_rounded : Icons.home_outlined,
            size: 26,
            color: navIconColor,
          ),
          Icon(
            _selectedIndex == 1
                ? Icons.receipt_long_rounded
                : Icons.receipt_long_outlined,
            size: 26,
            color: navIconColor,
          ),
          Icon(
            _selectedIndex == 2
                ? Icons.savings_rounded
                : Icons.savings_outlined,
            size: 26,
            color: navIconColor,
          ),
          Icon(
            _selectedIndex == 3
                ? Icons.person_rounded
                : Icons.person_outline_rounded,
            size: 26,
            color: navIconColor,
          ),
        ],
        onTap: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }

  Widget _buildDashboardBody({
    Key? key,
    required BuildContext context,
    required ThemeProvider themeProvider,
    required TransactionProvider txProvider,
    required AuthProvider authProvider,
    required Color seedColor,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    final displayName = authProvider.displayName.trim().isEmpty
        ? 'Anak Kos'
        : authProvider.displayName.trim();

    final balance = txProvider.balance;
    final budgetCycleRemaining = txProvider.budgetCycleRemaining;
    final hasBudgetTarget = txProvider.hasBudgetTarget;
    final totalIncome = txProvider.totalIncome;
    final totalExpense = txProvider.totalExpense;
    final safeDaily = txProvider.dailySafeLimit;
    final daysUntilPayday = txProvider.daysUntilPayday;
    final usedRatio = txProvider.expenseRatio;
    final usedPercent = txProvider.expensePercent;
    final recentTransactions = txProvider.recentTransactions;

    // Warna kartu status budget otomatis mengikuti persentase terpakai
    final Color statusColor;
    final Color statusBg;
    final Color statusBorder;
    final Color statusTextDark;
    final IconData statusIcon;

    if (usedPercent >= 85) {
      statusColor = AppTheme.expenseColor;
      statusBg = isDark ? const Color(0xFF2D1519) : const Color(0xFFFEF2F2);
      statusBorder = isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA);
      statusTextDark = isDark
          ? const Color(0xFFFCA5A5)
          : const Color(0xFF991B1B);
      statusIcon = Icons.warning_amber_rounded;
    } else if (usedPercent >= 60) {
      statusColor = AppTheme.warningColor;
      statusBg = isDark ? const Color(0xFF2B2110) : const Color(0xFFFFFBEB);
      statusBorder = isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A);
      statusTextDark = isDark
          ? const Color(0xFFFCD34D)
          : const Color(0xFF92400E);
      statusIcon = Icons.bolt_rounded;
    } else {
      statusColor = AppTheme.incomeColor;
      statusBg = isDark ? const Color(0xFF0E2924) : const Color(0xFFECFDF5);
      statusBorder = isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0);
      statusTextDark = isDark
          ? const Color(0xFF6EE7B7)
          : const Color(0xFF065F46);
      statusIcon = Icons.verified_rounded;
    }

    final categories = TransactionProvider.categoryColors.entries
        .where((e) => e.key != 'Uang Saku')
        .toList();

    return ListView(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
      children: [
        if (authProvider.isLoading)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(),
          ),
        if (authProvider.errorMessage != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    authProvider.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang profil',
                  onPressed: authProvider.loadSession,
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
        // Top Bar
        Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () => showEditProfileSheet(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        UserAvatar(
                          displayName: displayName,
                          avatarPath: authProvider.avatarPath,
                          radius: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo, $displayName!',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: primaryText,
                                ),
                              ),
                              Text(
                                'Budgetin • Atur uang saku lebih tenang',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Ubah Tema',
              visualDensity: VisualDensity.compact,
              onPressed: () => _openThemeSheet(context),
              icon: Icon(Icons.palette_outlined, color: primaryText, size: 22),
            ),
            IconButton(
              tooltip: 'Terang / Gelap',
              visualDensity: VisualDensity.compact,
              onPressed: () => themeProvider.setThemeMode(
                isDark ? ThemeMode.light : ThemeMode.dark,
              ),
              icon: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: primaryText,
                size: 22,
              ),
            ),
            IconButton(
              tooltip: 'Keluar',
              visualDensity: VisualDensity.compact,
              onPressed: () => _confirmLogout(context),
              icon: Icon(
                Icons.logout_rounded,
                color: Theme.of(context).colorScheme.error,
                size: 21,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Hero Saldo Card dengan angka count-up
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [seedColor, Color.lerp(seedColor, Colors.black, 0.25)!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: seedColor.withAlpha(60),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Saldo Bersih Tercatat',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _buildAnimatedRupiah(
                  value: balance,
                  showNegativeSign: true,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        !hasBudgetTarget
                            ? 'Budget Siklus'
                            : budgetCycleRemaining < 0
                            ? 'Melebihi Budget Siklus'
                            : 'Sisa Budget Siklus',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          hasBudgetTarget
                              ? _formatRupiah(
                                  budgetCycleRemaining,
                                  showNegativeSign: true,
                                )
                              : 'Belum diatur',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildHeroPill(
                      icon: Icons.arrow_upward_rounded,
                      label: 'Pemasukan',
                      value: totalIncome,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildHeroPill(
                      icon: Icons.arrow_downward_rounded,
                      label: 'Pengeluaran',
                      value: totalExpense,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Kartu Mode Tanggal Tua (otomatis berubah sesuai persentase budget)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: statusBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(42),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 15, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          txProvider.budgetStatus,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black26 : Colors.white,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$daysUntilPayday Hari Lagi Kiriman',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusTextDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Batas Budget Hari Ini',
                style: TextStyle(fontSize: 12, color: statusTextDark),
              ),
              Text(
                'Dari sisa budget siklus hingga kiriman',
                style: TextStyle(fontSize: 10, color: statusTextDark),
              ),
              const SizedBox(height: 2),
              if (hasBudgetTarget)
                _buildAnimatedRupiah(
                  value: safeDaily,
                  suffix: ' / hari',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : statusTextDark,
                  ),
                )
              else
                Text(
                  'Atur budget untuk melihat batas harian',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : statusTextDark,
                  ),
                ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: usedRatio),
                duration: const Duration(milliseconds: 950),
                curve: Curves.easeOutCubic,
                builder: (context, animatedRatio, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: animatedRatio,
                      minHeight: 8,
                      backgroundColor: isDark
                          ? Colors.white12
                          : statusColor.withAlpha(35),
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    hasBudgetTarget
                        ? '$usedPercent% Anggaran Siklus Terpakai'
                        : 'Anggaran siklus belum diatur',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusTextDark,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      txProvider.budgetTip,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: statusTextDark),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Quick Categories (klik untuk langsung filter di tab Transaksi)
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final entry = categories[index];
              final name = entry.key;
              final color = _parseHexColor(entry.value);
              return InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () {
                  txProvider.setSelectedCategory(name);
                  setState(() => _selectedIndex = 1);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),

        // Transaksi Terakhir Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Transaksi Terakhir',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: primaryText,
              ),
            ),
            TextButton(
              onPressed: () {
                txProvider.setSelectedCategory('Semua');
                setState(() => _selectedIndex = 1);
              },
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // Kondisi loading / data kosong / list transaksi
        if (txProvider.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (txProvider.errorMessage != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    txProvider.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang data',
                  onPressed: txProvider.refresh,
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          )
        else if (recentTransactions.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Icon(Icons.inbox_outlined, size: 42, color: mutedText),
                const SizedBox(height: 8),
                Text(
                  'Belum ada transaksi tercatat',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tekan tombol + untuk mulai mencatat pengeluaran atau pemasukan pertamamu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: mutedText),
                ),
              ],
            ),
          )
        else
          ...recentTransactions.map(
            (tx) => _buildTransactionCard(
              tx: tx,
              cardColor: cardColor,
              borderColor: borderColor,
              primaryText: primaryText,
              mutedText: mutedText,
            ),
          ),
      ],
    );
  }

  Widget _buildTransactionCard({
    required TransactionModel tx,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    final isIncome = tx.isIncome;
    final color = _parseHexColor(tx.colorHex);

    return Container(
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
              color: color.withAlpha(32),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_iconForCategory(tx.category), color: color, size: 22),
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
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isIncome ? '+' : '-'}${_formatRupiah(tx.amount)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isIncome ? AppTheme.incomeColor : AppTheme.expenseColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroPill({
    required IconData icon,
    required String label,
    required int value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(38),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _buildAnimatedRupiah(
                    value: value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

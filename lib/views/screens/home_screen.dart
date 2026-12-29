import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kosku_app/core/theme/app_theme.dart';
import 'package:kosku_app/providers/theme_provider.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Data dummy sementara sebelum disambungkan ke REST API Yasmin
  final int _totalIncome = 1500000;
  final int _totalExpense = 1080000;
  final int _daysUntilAllowance = 12;

  final List<_DummyTransaction> _recentTransactions = const [
    _DummyTransaction(
      title: 'Warteg Bu Ani',
      category: 'Makan',
      date: '22 Des 2026',
      amount: -18000,
      icon: Icons.restaurant_rounded,
      color: Color(0xFF10B981),
    ),
    _DummyTransaction(
      title: 'Laundry Kiloan',
      category: 'Laundry',
      date: '21 Des 2026',
      amount: -25000,
      icon: Icons.local_laundry_service_rounded,
      color: Color(0xFF3B82F6),
    ),
    _DummyTransaction(
      title: 'Print Makalah',
      category: 'Print',
      date: '20 Des 2026',
      amount: -12000,
      icon: Icons.print_rounded,
      color: Color(0xFF8B5CF6),
    ),
    _DummyTransaction(
      title: 'Kiriman Tambahan',
      category: 'Pemasukan',
      date: '19 Des 2026',
      amount: 200000,
      icon: Icons.payments_rounded,
      color: Color(0xFF0F766E),
    ),
  ];

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount.abs());
  }

  void _openThemeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final primaryText =
                isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
            final mutedText =
                isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
            final borderColor =
                isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(height: 16),
                    Text(
                      'Tampilan & Tema',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Atur mode layar dan warna aksen aplikasi.',
                      style: TextStyle(fontSize: 13, color: mutedText),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Mode Tampilan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildModeOption(
                          label: 'Terang',
                          icon: Icons.light_mode_rounded,
                          selected: themeProvider.themeMode == ThemeMode.light,
                          accent: themeProvider.seedColor,
                          borderColor: borderColor,
                          onTap: () =>
                              themeProvider.setThemeMode(ThemeMode.light),
                        ),
                        const SizedBox(width: 10),
                        _buildModeOption(
                          label: 'Gelap',
                          icon: Icons.dark_mode_rounded,
                          selected: themeProvider.themeMode == ThemeMode.dark,
                          accent: themeProvider.seedColor,
                          borderColor: borderColor,
                          onTap: () =>
                              themeProvider.setThemeMode(ThemeMode.dark),
                        ),
                        const SizedBox(width: 10),
                        _buildModeOption(
                          label: 'Sistem',
                          icon: Icons.brightness_auto_rounded,
                          selected: themeProvider.themeMode == ThemeMode.system,
                          accent: themeProvider.seedColor,
                          borderColor: borderColor,
                          onTap: () =>
                              themeProvider.setThemeMode(ThemeMode.system),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Warna Tema Aplikasi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: AppTheme.presets.map((preset) {
                        final isSelected =
                            themeProvider.seedColor.toARGB32() ==
                                preset.color.toARGB32();
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () =>
                              themeProvider.setSeedColor(preset.color),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: preset.color,
                                    shape: BoxShape.circle,
                                    border: isSelected
                                        ? Border.all(
                                            color: primaryText,
                                            width: 3,
                                          )
                                        : null,
                                  ),
                                  child: isSelected
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  preset.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: isSelected ? primaryText : mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModeOption({
    required String label,
    required IconData icon,
    required bool selected,
    required Color accent,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? accent.withAlpha(30) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : borderColor,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: selected ? accent : null),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? accent : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final seedColor = themeProvider.seedColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final primaryText =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final mutedText =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final balance = _totalIncome - _totalExpense;
    final safeDaily = _daysUntilAllowance > 0
        ? (balance / _daysUntilAllowance).floor()
        : balance;
    final usedRatio =
        _totalIncome > 0 ? (_totalExpense / _totalIncome).clamp(0.0, 1.0) : 0.0;
    final usedPercent = (usedRatio * 100).round();

    return Scaffold(
      body: SafeArea(
        child: _selectedIndex == 0
            ? _buildDashboardBody(
                context: context,
                themeProvider: themeProvider,
                seedColor: seedColor,
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                primaryText: primaryText,
                mutedText: mutedText,
                balance: balance,
                safeDaily: safeDaily,
                usedRatio: usedRatio,
                usedPercent: usedPercent,
              )
            : _buildPlaceholderTab(
                tabIndex: _selectedIndex,
                primaryText: primaryText,
                mutedText: mutedText,
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Form Tambah Transaksi akan dibuat di tahap berikutnya.'),
            ),
          );
        },
        backgroundColor: seedColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: mutedText,
        backgroundColor: cardColor,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long_rounded),
            label: 'Transaksi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.savings_outlined),
            activeIcon: Icon(Icons.savings_rounded),
            label: 'Budget',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardBody({
    required BuildContext context,
    required ThemeProvider themeProvider,
    required Color seedColor,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required int balance,
    required int safeDaily,
    required double usedRatio,
    required int usedPercent,
  }) {
    final categories = const [
      ('Makan', Color(0xFF10B981)),
      ('Kos', Color(0xFFF59E0B)),
      ('Laundry', Color(0xFF3B82F6)),
      ('Print', Color(0xFF8B5CF6)),
      ('Hiburan', Color(0xFFEC4899)),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Top Bar
        Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: seedColor.withAlpha(35),
              child: Text(
                'A',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, Anak Kos!',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  Text(
                    'KosKu • Atur uang saku lebih tenang',
                    style: TextStyle(fontSize: 12, color: mutedText),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Ubah Tema',
              onPressed: () => _openThemeSheet(context),
              icon: Icon(Icons.palette_outlined, color: primaryText),
            ),
            IconButton(
              tooltip: 'Terang / Gelap',
              onPressed: () => themeProvider.setThemeMode(
                isDark ? ThemeMode.light : ThemeMode.dark,
              ),
              icon: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: primaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Hero Saldo Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                seedColor,
                Color.lerp(seedColor, Colors.black, 0.25)!,
              ],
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
                'Sisa Saldo Bulan Ini',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formatRupiah(balance),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildHeroPill(
                      icon: Icons.arrow_upward_rounded,
                      label: 'Pemasukan',
                      value: _formatRupiah(_totalIncome),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildHeroPill(
                      icon: Icons.arrow_downward_rounded,
                      label: 'Pengeluaran',
                      value: _formatRupiah(_totalExpense),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Mode Tanggal Tua Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2B2110) : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A),
            ),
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
                      color: AppTheme.warningColor.withAlpha(45),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 15,
                          color: Color(0xFFD97706),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Mode Siaga',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFD97706),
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
                      color: isDark ? const Color(0xFF3F3014) : Colors.white,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$_daysUntilAllowance Hari Lagi Kiriman',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFFFCD34D)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Batas Aman Hari Ini',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? const Color(0xFFFDE68A)
                      : const Color(0xFF92400E),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${_formatRupiah(safeDaily)} / hari',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFF78350F),
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: usedRatio,
                  minHeight: 8,
                  backgroundColor: isDark
                      ? const Color(0xFF451A03)
                      : const Color(0xFFFEF3C7),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.warningColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$usedPercent% Anggaran Terpakai',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFFCD34D)
                          : const Color(0xFFB45309),
                    ),
                  ),
                  Text(
                    'Tahan dulu jajan kopi!',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF92400E),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Quick Categories
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final (name, color) = categories[index];
              return Container(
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
              onPressed: () => setState(() => _selectedIndex = 1),
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // List Transaksi
        ..._recentTransactions.map((tx) {
          final isIncome = tx.amount >= 0;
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
                    color: tx.color.withAlpha(32),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(tx.icon, color: tx.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${tx.category} • ${tx.date}',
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
                    color: isIncome
                        ? AppTheme.incomeColor
                        : AppTheme.expenseColor,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHeroPill({
    required IconData icon,
    required String label,
    required String value,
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
                  child: Text(
                    value,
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

  Widget _buildPlaceholderTab({
    required int tabIndex,
    required Color primaryText,
    required Color mutedText,
  }) {
    final labels = ['', 'Riwayat Transaksi', 'Pengaturan Budget', 'Profil & Tentang'];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.construction_rounded,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              labels[tabIndex],
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Halaman ini akan kita isi di langkah selanjutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: mutedText),
            ),
          ],
        ),
      ),
    );
  }
}

class _DummyTransaction {
  final String title;
  final String category;
  final String date;
  final int amount;
  final IconData icon;
  final Color color;

  const _DummyTransaction({
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.icon,
    required this.color,
  });
}
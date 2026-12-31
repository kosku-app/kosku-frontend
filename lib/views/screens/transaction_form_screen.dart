import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kosku_app/core/theme/app_theme.dart';
import 'package:kosku_app/models/transaction_model.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:provider/provider.dart';

class TransactionFormScreen extends StatefulWidget {
  final TransactionModel? transaction;

  const TransactionFormScreen({super.key, this.transaction});

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _type = 'pengeluaran';
  String _selectedCategory = 'Makan';
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitting = false;

  bool get _isEditing => widget.transaction != null;

  static const List<int> _quickAmounts = [10000, 15000, 25000, 50000, 100000];

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    if (tx != null) {
      _type = tx.type;
      _selectedCategory = tx.category;
      _selectedDate = tx.date;
      _titleController.text = tx.title;
      _amountController.text = tx.amount.toString();
      _noteController.text = tx.note;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Color _parseHexColor(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    final fullHex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    final value = int.tryParse(fullHex, radix: 16);
    if (value == null) return const Color(0xFF0F766E);
    return Color(value);
  }

  String _formatQuickAmount(int amount) {
    return '${amount ~/ 1000}rb';
  }

  String _formatRupiahPreview(String raw) {
    final amount = int.tryParse(raw.trim());
    if (amount == null || amount <= 0) return '';
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  void _onTypeChanged(String newType) {
    if (_type == newType) return;
    setState(() {
      _type = newType;
      if (newType == 'pemasukan' && _selectedCategory != 'Uang Saku') {
        _selectedCategory = 'Uang Saku';
      } else if (newType == 'pengeluaran' && _selectedCategory == 'Uang Saku') {
        _selectedCategory = 'Makan';
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    final colorHex =
        TransactionProvider.categoryColors[_selectedCategory] ?? '#0F766E';
    final txProvider = context.read<TransactionProvider>();

    setState(() => _isSubmitting = true);

    final String? error;
    if (_isEditing) {
      final updated = widget.transaction!.copyWith(
        title: _titleController.text.trim(),
        type: _type,
        amount: amount,
        category: _selectedCategory,
        colorHex: colorHex,
        date: _selectedDate,
        note: _noteController.text.trim(),
      );
      error = await txProvider.updateTransaction(updated);
    } else {
      final newTx = TransactionModel(
        id: '',
        title: _titleController.text.trim(),
        type: _type,
        amount: amount,
        category: _selectedCategory,
        colorHex: colorHex,
        date: _selectedDate,
        note: _noteController.text.trim(),
      );
      error = await txProvider.addTransaction(newTx);
    }

    if (!mounted) return;
    if (error != null) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), behavior: SnackBarBehavior.floating),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Transaksi berhasil diperbarui.'
              : 'Transaksi baru berhasil ditambahkan.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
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

    final isIncome = _type == 'pemasukan';
    final accentColor = isIncome ? AppTheme.incomeColor : AppTheme.expenseColor;
    final amountPreview = _formatRupiahPreview(_amountController.text);

    // Pastikan kategori lama tetap muncul jika sedang mengedit data kustom
    final categories = <String>{
      ...TransactionProvider.categoryColors.keys,
      _selectedCategory,
    }.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Transaksi' : 'Tambah Transaksi',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Switch Jenis Transaksi (Pengeluaran / Pemasukan)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  _buildTypeTab(
                    label: 'Pengeluaran',
                    icon: Icons.arrow_downward_rounded,
                    selected: !isIncome,
                    activeColor: AppTheme.expenseColor,
                    mutedText: mutedText,
                    onTap: () => _onTypeChanged('pengeluaran'),
                  ),
                  _buildTypeTab(
                    label: 'Pemasukan',
                    icon: Icons.arrow_upward_rounded,
                    selected: isIncome,
                    activeColor: AppTheme.incomeColor,
                    mutedText: mutedText,
                    onTap: () => _onTypeChanged('pemasukan'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Input Nominal Utama
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.45),
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nominal',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: mutedText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                    decoration: InputDecoration(
                      prefixText: 'Rp ',
                      prefixStyle: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: accentColor.withValues(alpha: 0.8),
                      ),
                      hintText: '0',
                      hintStyle: TextStyle(
                        color: mutedText.withValues(alpha: 0.5),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    validator: (value) {
                      final raw = value?.trim() ?? '';
                      if (raw.isEmpty) return 'Nominal wajib diisi';
                      final parsed = int.tryParse(raw);
                      if (parsed == null || parsed <= 0) {
                        return 'Nominal harus lebih dari 0';
                      }
                      return null;
                    },
                  ),
                  if (amountPreview.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Terbaca: $amountPreview',
                      style: TextStyle(fontSize: 11.5, color: mutedText),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _quickAmounts.map((value) {
                      return ActionChip(
                        label: Text(
                          _formatQuickAmount(value),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final text = value.toString();
                          setState(() {
                            _amountController.value = TextEditingValue(
                              text: text,
                              selection: TextSelection.collapsed(
                                offset: text.length,
                              ),
                            );
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Input Judul
            Text(
              'Judul Transaksi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: isIncome
                    ? 'Contoh: Kiriman Bulanan'
                    : 'Contoh: Makan Siang Warteg',
                prefixIcon: const Icon(Icons.edit_outlined),
                filled: true,
                fillColor: cardColor,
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
                    width: 1.8,
                  ),
                ),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Judul transaksi wajib diisi';
                if (text.length < 3) return 'Judul minimal 3 karakter';
                return null;
              },
            ),
            const SizedBox(height: 18),

            // Pilihan Kategori
            Text(
              'Kategori',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((category) {
                final isSelected = _selectedCategory == category;
                final hex =
                    TransactionProvider.categoryColors[category] ?? '#0F766E';
                final catColor = _parseHexColor(hex);

                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  avatar: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : catColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  selectedColor: catColor,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : primaryText,
                  ),
                  side: BorderSide(color: isSelected ? catColor : borderColor),
                  showCheckmark: false,
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // Pemilih Tanggal
            Text(
              'Tanggal Transaksi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        DateFormat(
                          'EEEE, d MMMM yyyy',
                          'id_ID',
                        ).format(_selectedDate),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: primaryText,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: mutedText),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Catatan Opsional
            Text(
              'Catatan (Opsional)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Tambahkan detail kalau perlu...',
                filled: true,
                fillColor: cardColor,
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
                    width: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),

            // Tombol Simpan
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _isEditing ? Icons.check_rounded : Icons.save_rounded,
                      ),
                label: Text(
                  _isEditing ? 'Perbarui Transaksi' : 'Simpan Transaksi',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required Color mutedText,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? activeColor.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(
                    color: activeColor.withValues(alpha: 0.55),
                    width: 1.2,
                  )
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? activeColor : mutedText),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeColor : mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

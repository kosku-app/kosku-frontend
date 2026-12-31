import 'package:flutter/material.dart';

/// Model data untuk satu catatan transaksi pemasukan atau pengeluaran.
class TransactionModel {
  final String id;
  final String title;
  final String type; // 'pemasukan' atau 'pengeluaran'
  final int amount;
  final String category;
  final String colorHex; // Contoh: '#0F766E'
  final DateTime date;
  final String note;
  final String receiptPath; // Path lokal atau URL foto struk (opsional)

  const TransactionModel({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.category,
    required this.colorHex,
    required this.date,
    this.note = '',
    this.receiptPath = '',
  });

  bool get isIncome => type == 'pemasukan';

  String get databaseType => switch (type) {
    'pemasukan' => 'income',
    'pengeluaran' => 'expense',
    _ => throw FormatException('Jenis transaksi tidak dikenal: $type'),
  };

  /// Mengubah string hex warna menjadi object Color Flutter.
  Color get labelColor {
    final cleaned = colorHex.replaceAll('#', '').trim();
    final fullHex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    final parsed = int.tryParse(fullHex, radix: 16);
    return Color(parsed ?? 0xFF0F766E);
  }

  /// Membuat salinan data dengan beberapa field yang diubah (berguna saat edit).
  TransactionModel copyWith({
    String? id,
    String? title,
    String? type,
    int? amount,
    String? category,
    String? colorHex,
    DateTime? date,
    String? note,
    String? receiptPath,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      colorHex: colorHex ?? this.colorHex,
      date: date ?? this.date,
      note: note ?? this.note,
      receiptPath: receiptPath ?? this.receiptPath,
    );
  }

  /// Mengubah row Supabase menjadi object transaksi aplikasi.
  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    final parsedAmount = rawAmount is num
        ? rawAmount.toInt()
        : int.tryParse(rawAmount?.toString() ?? '');
    if (parsedAmount == null) {
      throw const FormatException('Nominal transaksi tidak valid.');
    }

    final type = switch (json['type']) {
      'income' => 'pemasukan',
      'expense' => 'pengeluaran',
      _ => throw FormatException(
        'Jenis transaksi Supabase tidak dikenal: ${json['type']}',
      ),
    };
    final date = DateTime.tryParse(json['transaction_date']?.toString() ?? '');
    if (date == null) {
      throw const FormatException('Tanggal transaksi tidak valid.');
    }

    return TransactionModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      type: type,
      amount: parsedAmount,
      category: json['category']?.toString() ?? 'Lainnya',
      colorHex: json['color_hex']?.toString() ?? '#0F766E',
      date: date,
      note: json['note']?.toString() ?? '',
      receiptPath: json['receipt_path']?.toString() ?? '',
    );
  }

  /// Membuat payload insert dengan seluruh kolom NOT NULL terisi.
  Map<String, dynamic> toSupabaseJson({required String userId}) {
    return {
      'user_id': userId,
      'title': title,
      'type': databaseType,
      'amount': amount,
      'category': category,
      'color_hex': colorHex,
      'transaction_date': date.toIso8601String().split('T').first,
      'note': note,
      'receipt_path': receiptPath,
    };
  }

  Map<String, dynamic> toSupabaseUpdateJson() {
    return {
      'title': title,
      'type': databaseType,
      'amount': amount,
      'category': category,
      'color_hex': colorHex,
      'transaction_date': date.toIso8601String().split('T').first,
      'note': note,
      'receipt_path': receiptPath,
    };
  }
}

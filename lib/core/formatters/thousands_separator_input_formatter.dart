import 'package:flutter/services.dart';

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    final requestedOffset = newValue.selection.extentOffset
        .clamp(0, newValue.text.length)
        .toInt();
    final digitsBeforeCaret = newValue.text
        .substring(0, requestedOffset)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    var formattedOffset = 0;
    var digitsSeen = 0;
    if (digitsBeforeCaret > 0) {
      for (var index = 0; index < formatted.length; index++) {
        if (_isDigit(formatted.codeUnitAt(index))) {
          digitsSeen++;
          if (digitsSeen == digitsBeforeCaret) {
            formattedOffset = index + 1;
            break;
          }
        }
      }
    }
    if (digitsBeforeCaret >= digits.length) {
      formattedOffset = formatted.length;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formattedOffset),
    );
  }

  bool _isDigit(int codeUnit) => codeUnit >= 48 && codeUnit <= 57;
}

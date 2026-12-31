import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_app/core/formatters/thousands_separator_input_formatter.dart';

void main() {
  const formatter = ThousandsSeparatorInputFormatter();

  test('adds Indonesian thousands separators and keeps the caret position', () {
    final formatted = formatter.formatEditUpdate(
      const TextEditingValue(
        text: '5000',
        selection: TextSelection.collapsed(offset: 4),
      ),
      const TextEditingValue(
        text: '50000',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );

    expect(formatted.text, '50.000');
    expect(formatted.selection, const TextSelection.collapsed(offset: 6));
  });

  test('removes non-digit characters from pasted input', () {
    final formatted = formatter.formatEditUpdate(
      const TextEditingValue(),
      const TextEditingValue(
        text: 'Rp 1.500.000',
        selection: TextSelection.collapsed(offset: 12),
      ),
    );

    expect(formatted.text, '1.500.000');
    expect(formatted.selection, const TextSelection.collapsed(offset: 9));
  });
}

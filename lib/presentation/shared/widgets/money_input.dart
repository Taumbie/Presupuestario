import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format/currency.dart';

class _CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return const TextEditingValue();
    }
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final value = int.tryParse(digits);
    if (value == null) return oldValue;
    final formatted = CurrencyFormatter.formatPlain(value);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class MoneyInput extends StatelessWidget {
  const MoneyInput({
    super.key,
    required this.controller,
    this.label = 'Monto',
    this.hint,
    this.onChanged,
    this.autofocus = false,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final ValueChanged<int?>? onChanged;
  final bool autofocus;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: false),
      inputFormatters: [_CurrencyInputFormatter()],
      validator: validator,
      onChanged: (raw) {
        final value = CurrencyFormatter.parseClp(raw);
        onChanged?.call(value);
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: '\$ ',
        prefixStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

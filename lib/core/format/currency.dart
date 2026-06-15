import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _plain = NumberFormat.decimalPattern('es_CL')
    ..maximumFractionDigits = 0;

  static String formatClp(num value) {
    final formatted = _plain.format(value);
    return '\$ $formatted';
  }

  static String formatPlain(num value) => _plain.format(value);

  static int? parseClp(String input) {
    if (input.isEmpty) return null;
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }
}

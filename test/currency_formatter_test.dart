import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:presupuestario/core/format/currency.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es_CL');
  });

  group('CurrencyFormatter', () {
    test('Formatea CLP con separador de miles y simbolo', () {
      final result = CurrencyFormatter.formatClp(523600);
      expect(result, '\$ 523.600');
    });

    test('Formatea cero correctamente', () {
      expect(CurrencyFormatter.formatClp(0), '\$ 0');
    });

    test('Formato plano sin simbolo', () {
      expect(CurrencyFormatter.formatPlain(523600), '523.600');
    });

    test('parseClp acepta separadores y simbolos', () {
      expect(CurrencyFormatter.parseClp('\$ 523.600'), 523600);
      expect(CurrencyFormatter.parseClp('1.000.000'), 1000000);
      expect(CurrencyFormatter.parseClp(''), null);
      expect(CurrencyFormatter.parseClp('abc'), null);
      expect(CurrencyFormatter.parseClp('100'), 100);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:presupuestario/core/utils/budget_calculator.dart';

void main() {
  group('BudgetCalculator', () {
    test('IVA con tasa 19% redondea al peso', () {
      expect(BudgetCalculator.taxAmount(subtotal: 440000, taxRate: 0.19), 83600);
    });

    test('Total suma subtotal e IVA correctamente', () {
      final totals = BudgetCalculator.compute(subtotal: 440000, taxRate: 0.19);
      expect(totals.subtotal, 440000);
      expect(totals.taxAmount, 83600);
      expect(totals.total, 523600);
    });

    test('IVA cero retorna solo subtotal', () {
      final totals = BudgetCalculator.compute(subtotal: 100000, taxRate: 0);
      expect(totals.taxAmount, 0);
      expect(totals.total, 100000);
    });

    test('Subtotal cero no genera IVA ni total negativo', () {
      final totals = BudgetCalculator.compute(subtotal: 0, taxRate: 0.19);
      expect(totals.taxAmount, 0);
      expect(totals.total, 0);
    });

    test('IVA fraccionario redondea correctamente (subtotal impar)', () {
      final totals = BudgetCalculator.compute(subtotal: 12345, taxRate: 0.19);
      expect(totals.taxAmount, 2346);
      expect(totals.total, 14691);
    });
  });
}

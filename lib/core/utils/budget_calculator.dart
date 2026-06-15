class BudgetCalculator {
  BudgetCalculator._();

  static int taxAmount({required int subtotal, required double taxRate}) {
    if (subtotal <= 0) return 0;
    if (taxRate <= 0) return 0;
    final raw = subtotal * taxRate;
    return raw.round();
  }

  static int total({required int subtotal, required double taxRate}) {
    final tax = taxAmount(subtotal: subtotal, taxRate: taxRate);
    return subtotal + tax;
  }

  static BudgetTotals compute({required int subtotal, required double taxRate}) {
    final tax = taxAmount(subtotal: subtotal, taxRate: taxRate);
    return BudgetTotals(
      subtotal: subtotal,
      taxRate: taxRate,
      taxAmount: tax,
      total: subtotal + tax,
    );
  }
}

class BudgetTotals {
  const BudgetTotals({
    required this.subtotal,
    required this.taxRate,
    required this.taxAmount,
    required this.total,
  });

  final int subtotal;
  final double taxRate;
  final int taxAmount;
  final int total;
}

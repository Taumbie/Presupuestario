import 'package:flutter/material.dart';

import '../../../core/format/currency.dart';
import '../../../core/utils/budget_calculator.dart';

class BudgetTotalsCard extends StatelessWidget {
  const BudgetTotalsCard({
    super.key,
    required this.subtotal,
    required this.taxRate,
  });

  final int subtotal;
  final double taxRate;

  @override
  Widget build(BuildContext context) {
    final totals = BudgetCalculator.compute(subtotal: subtotal, taxRate: taxRate);
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(
              context,
              label: 'Mano de obra',
              value: CurrencyFormatter.formatClp(totals.subtotal),
            ),
            const SizedBox(height: 6),
            _row(
              context,
              label: 'IVA ${(taxRate * 100).toStringAsFixed(0)}%',
              value: CurrencyFormatter.formatClp(totals.taxAmount),
              muted: true,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1),
            ),
            Row(
              children: [
                const Text(
                  'TOTAL',
                  style:
                      TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
                ),
                const Spacer(),
                Text(
                  CurrencyFormatter.formatClp(totals.total),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context,
      {required String label, required String value, bool muted = false}) {
    final color = muted ? Theme.of(context).colorScheme.onSurfaceVariant : null;
    return Row(
      children: [
        Expanded(child: Text(label, style: TextStyle(color: color))),
        Text(value,
            style: TextStyle(fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}

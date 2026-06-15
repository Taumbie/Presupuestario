import 'package:flutter_test/flutter_test.dart';
import 'package:presupuestario/domain/models/budget.dart';
import 'package:presupuestario/domain/models/budget_item.dart';
import 'package:presupuestario/domain/models/client.dart';

void main() {
  group('Budget model', () {
    test('formattedNumber genera padding a 4 digitos', () {
      final budget = _sampleBudget(number: 1);
      expect(budget.formattedNumber, '#0001');
      final big = _sampleBudget(number: 1234);
      expect(big.formattedNumber, '#1234');
    });

    test('toJson / fromJson preserva campos clave', () {
      final original = _sampleBudget(number: 42);
      final json = original.toJson();
      final restored = Budget.fromJson(json);
      expect(restored.number, original.number);
      expect(restored.subtotal, original.subtotal);
      expect(restored.total, original.total);
      expect(restored.status, original.status);
    });

    test('BudgetStatus.fromCode maneja codigos desconocidos', () {
      expect(BudgetStatus.fromCode('???'), BudgetStatus.draft);
      expect(BudgetStatus.fromCode('accepted'), BudgetStatus.accepted);
    });
  });

  group('Client model', () {
    test('copyWith conserva createdAt y actualiza updatedAt si se pasa', () {
      final c = Client(
        id: 'a',
        userId: 'u',
        name: 'Carlos',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );
      final updated = c.copyWith(
        name: 'Carlos Perez',
        updatedAt: DateTime(2026, 6, 14),
      );
      expect(updated.name, 'Carlos Perez');
      expect(updated.createdAt, c.createdAt);
      expect(updated.updatedAt, DateTime(2026, 6, 14));
    });
  });

  group('BudgetItem model', () {
    test('fromJson aplica defaults para campos opcionales', () {
      final item = BudgetItem.fromJson(const {
        'id': 'item-1',
        'budget_id': 'budget-1',
        'description': 'instalacion enchufe',
        'created_at': '2026-06-14T10:00:00Z',
      });
      expect(item.position, 0);
      expect(item.description, 'instalacion enchufe');
    });
  });
}

Budget _sampleBudget({required int number}) {
  return Budget(
    id: 'b-$number',
    userId: 'u',
    clientId: 'c-1',
    number: number,
    date: DateTime(2026, 6, 14),
    validityDays: 5,
    executionDays: 3,
    subtotal: 440000,
    taxRate: 0.19,
    taxAmount: 83600,
    total: 523600,
    materialsNote: 'Todos los materiales incluidos',
    status: BudgetStatus.draft,
    createdAt: DateTime(2026, 6, 14),
    updatedAt: DateTime(2026, 6, 14),
  );
}

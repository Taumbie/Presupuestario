import 'package:flutter_test/flutter_test.dart';
import 'package:presupuestario/data/backup/backup_service.dart';
import 'package:presupuestario/domain/models/budget.dart';
import 'package:presupuestario/domain/models/budget_item.dart';
import 'package:presupuestario/domain/models/client.dart';
import 'package:presupuestario/domain/models/user_settings.dart';

UserSettings _settings() {
  final now = DateTime(2026, 6, 14, 10, 0);
  return UserSettings(
    userId: 'user-1',
    businessName: 'Mi Negocio',
    contactName: 'Carlos',
    phone: '983271052',
    email: 'carlos@test.cl',
    address: 'Santiago',
    defaultTaxRate: 0.19,
    defaultValidityDays: 5,
    defaultExecutionDays: 3,
    nextBudgetNumber: 7,
    createdAt: now,
    updatedAt: now,
  );
}

Client _client() {
  final now = DateTime(2026, 6, 13, 9, 0);
  return Client(
    id: 'client-1',
    userId: 'user-1',
    name: 'Hacer casa Ayun',
    phone: '999999999',
    email: null,
    address: null,
    notes: null,
    createdAt: now,
    updatedAt: now,
  );
}

Budget _budget() {
  final now = DateTime(2026, 6, 13, 9, 30);
  return Budget(
    id: 'budget-1',
    userId: 'user-1',
    clientId: 'client-1',
    number: 6,
    date: DateTime(2026, 6, 13),
    validityDays: 5,
    executionDays: 3,
    subtotal: 440000,
    taxRate: 0.19,
    taxAmount: 83600,
    total: 523600,
    materialsNote: 'Materiales incluidos',
    status: BudgetStatus.sent,
    createdAt: now,
    updatedAt: now,
    items: const [],
    client: null,
  );
}

BudgetItem _item() {
  return BudgetItem(
    id: 'item-1',
    budgetId: 'budget-1',
    description: 'Conexion de puerta peatonal',
    position: 0,
    createdAt: DateTime(2026, 6, 13, 9, 31),
  );
}

void main() {
  group('BackupData', () {
    test('encode/decode round-trip preserva todos los campos', () {
      final original = BackupData(
        version: 1,
        exportedAt: DateTime(2026, 6, 14, 12, 0),
        settings: _settings(),
        clients: [_client()],
        budgets: [_budget()],
        budgetItems: [_item()],
      );
      final encoded = original.encode();
      final decoded = BackupData.decode(encoded);
      expect(decoded.version, 1);
      expect(decoded.settings.businessName, 'Mi Negocio');
      expect(decoded.settings.nextBudgetNumber, 7);
      expect(decoded.clients, hasLength(1));
      expect(decoded.clients.first.name, 'Hacer casa Ayun');
      expect(decoded.budgets.first.total, 523600);
      expect(decoded.budgets.first.status, BudgetStatus.sent);
      expect(decoded.budgetItems.first.description, 'Conexion de puerta peatonal');
    });

    test('decode rechaza archivos que no son de Presupuestario', () {
      const bad = '{"app":"OtraApp","version":1}';
      expect(() => BackupData.decode(bad), throwsFormatException);
    });

    test('decode rechaza versiones mas nuevas', () {
      final newer = '{"app":"Presupuestario","version":99,"exported_at":"2026-06-14T00:00:00Z","settings":{"user_id":"u","business_name":"x","default_tax_rate":0.19,"default_validity_days":5,"default_execution_days":3,"next_budget_number":1,"created_at":"2026-06-14T00:00:00Z","updated_at":"2026-06-14T00:00:00Z"},"clients":[],"budgets":[],"budget_items":[]}';
      expect(() => BackupData.decode(newer), throwsFormatException);
    });
  });
}

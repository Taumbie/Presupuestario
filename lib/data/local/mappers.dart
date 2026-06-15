import 'package:drift/drift.dart';

import '../../domain/models/budget.dart';
import '../../domain/models/budget_item.dart';
import '../../domain/models/client.dart';
import '../../domain/models/user_settings.dart';
import '../local/database.dart';

UserSettings userSettingsFromRow(UserSettingsRow row) {
  return UserSettings(
    userId: row.userId,
    businessName: row.businessName,
    contactName: row.contactName,
    phone: row.phone,
    email: row.email,
    address: row.address,
    defaultTaxRate: row.defaultTaxRate,
    defaultValidityDays: row.defaultValidityDays,
    defaultExecutionDays: row.defaultExecutionDays,
    nextBudgetNumber: row.nextBudgetNumber,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

UserSettingsTableCompanion userSettingsToCompanion(UserSettings settings) {
  return UserSettingsTableCompanion(
    userId: Value(settings.userId),
    businessName: Value(settings.businessName),
    contactName: Value(settings.contactName),
    phone: Value(settings.phone),
    email: Value(settings.email),
    address: Value(settings.address),
    defaultTaxRate: Value(settings.defaultTaxRate),
    defaultValidityDays: Value(settings.defaultValidityDays),
    defaultExecutionDays: Value(settings.defaultExecutionDays),
    nextBudgetNumber: Value(settings.nextBudgetNumber),
    createdAt: Value(settings.createdAt),
    updatedAt: Value(settings.updatedAt),
  );
}

Client clientFromRow(ClientRow row) {
  return Client(
    id: row.id,
    userId: row.userId,
    name: row.name,
    phone: row.phone,
    email: row.email,
    address: row.address,
    notes: row.notes,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

ClientsTableCompanion clientToCompanion(Client client) {
  return ClientsTableCompanion(
    id: Value(client.id),
    userId: Value(client.userId),
    name: Value(client.name),
    phone: Value(client.phone),
    email: Value(client.email),
    address: Value(client.address),
    notes: Value(client.notes),
    createdAt: Value(client.createdAt),
    updatedAt: Value(client.updatedAt),
  );
}

BudgetItem budgetItemFromRow(BudgetItemRow row) {
  return BudgetItem(
    id: row.id,
    budgetId: row.budgetId,
    description: row.description,
    position: row.position,
    createdAt: row.createdAt,
  );
}

BudgetItemsTableCompanion budgetItemToCompanion(BudgetItem item) {
  return BudgetItemsTableCompanion(
    id: Value(item.id),
    budgetId: Value(item.budgetId),
    description: Value(item.description),
    position: Value(item.position),
    createdAt: Value(item.createdAt),
  );
}

Budget budgetFromRow(
  BudgetRow row, {
  List<BudgetItem> items = const [],
  Client? client,
}) {
  return Budget(
    id: row.id,
    userId: row.userId,
    clientId: row.clientId,
    number: row.number,
    date: row.date,
    validityDays: row.validityDays,
    executionDays: row.executionDays,
    subtotal: row.subtotal,
    taxRate: row.taxRate,
    taxAmount: row.taxAmount,
    total: row.total,
    materialsNote: row.materialsNote,
    status: BudgetStatus.fromCode(row.status),
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    items: items,
    client: client,
  );
}

BudgetsTableCompanion budgetToCompanion(Budget budget) {
  return BudgetsTableCompanion(
    id: Value(budget.id),
    userId: Value(budget.userId),
    clientId: Value(budget.clientId),
    number: Value(budget.number),
    date: Value(budget.date),
    validityDays: Value(budget.validityDays),
    executionDays: Value(budget.executionDays),
    subtotal: Value(budget.subtotal),
    taxRate: Value(budget.taxRate),
    taxAmount: Value(budget.taxAmount),
    total: Value(budget.total),
    materialsNote: Value(budget.materialsNote),
    status: Value(budget.status.code),
    createdAt: Value(budget.createdAt),
    updatedAt: Value(budget.updatedAt),
  );
}

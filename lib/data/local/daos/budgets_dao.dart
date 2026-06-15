import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/budget_items_table.dart';
import '../tables/budgets_table.dart';
import '../tables/clients_table.dart';

part 'budgets_dao.g.dart';

class BudgetWithRelations {
  BudgetWithRelations({
    required this.budget,
    required this.items,
    this.client,
  });

  final BudgetRow budget;
  final List<BudgetItemRow> items;
  final ClientRow? client;
}

@DriftAccessor(tables: [BudgetsTable, BudgetItemsTable, ClientsTable])
class BudgetsDao extends DatabaseAccessor<AppDatabase> with _$BudgetsDaoMixin {
  BudgetsDao(super.db);

  Stream<List<BudgetRow>> watchAllByUser(String userId) {
    return (select(budgetsTable)
          ..where((b) => b.userId.equals(userId))
          ..orderBy([
            (b) => OrderingTerm(expression: b.date, mode: OrderingMode.desc),
            (b) => OrderingTerm(expression: b.number, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<List<BudgetRow>> findAllByUser(String userId) {
    return (select(budgetsTable)
          ..where((b) => b.userId.equals(userId))
          ..orderBy([
            (b) => OrderingTerm(expression: b.date, mode: OrderingMode.desc),
            (b) => OrderingTerm(expression: b.number, mode: OrderingMode.desc),
          ]))
        .get();
  }

  Future<List<BudgetRow>> findByClient(String clientId) {
    return (select(budgetsTable)
          ..where((b) => b.clientId.equals(clientId))
          ..orderBy([
            (b) => OrderingTerm(expression: b.date, mode: OrderingMode.desc),
          ]))
        .get();
  }

  Future<BudgetRow?> findById(String id) {
    return (select(budgetsTable)..where((b) => b.id.equals(id))).getSingleOrNull();
  }

  Future<List<BudgetItemRow>> findItems(String budgetId) {
    return (select(budgetItemsTable)
          ..where((i) => i.budgetId.equals(budgetId))
          ..orderBy([(i) => OrderingTerm(expression: i.position)]))
        .get();
  }

  Future<BudgetWithRelations?> findWithRelations(String id) async {
    final row = await findById(id);
    if (row == null) return null;
    final items = await findItems(id);
    ClientRow? client;
    if (row.clientId != null) {
      client = await (select(clientsTable)
            ..where((c) => c.id.equals(row.clientId!)))
          .getSingleOrNull();
    }
    return BudgetWithRelations(budget: row, items: items, client: client);
  }

  Future<List<BudgetRow>> search(String userId, String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return findAllByUser(userId);

    final like = '%$trimmed%';
    final numeric = int.tryParse(trimmed.replaceAll('#', ''));

    final clientIds = await (select(clientsTable)
          ..where((c) => c.userId.equals(userId) & c.name.like(like)))
        .map((r) => r.id)
        .get();

    final itemBudgetIds = await (selectOnly(budgetItemsTable, distinct: true)
          ..addColumns([budgetItemsTable.budgetId])
          ..where(budgetItemsTable.description.like(like)))
        .map((r) => r.read(budgetItemsTable.budgetId)!)
        .get();

    final query2 = select(budgetsTable)
      ..where((b) {
        Expression<bool> expr = b.userId.equals(userId);
        Expression<bool>? matches;
        if (clientIds.isNotEmpty) {
          matches = b.clientId.isIn(clientIds);
        }
        if (itemBudgetIds.isNotEmpty) {
          final byItem = b.id.isIn(itemBudgetIds);
          matches = matches == null ? byItem : (matches | byItem);
        }
        if (numeric != null) {
          final byNumber = b.number.equals(numeric);
          matches = matches == null ? byNumber : (matches | byNumber);
        }
        if (matches != null) {
          expr = expr & matches;
        } else {
          expr = expr & const Constant(false);
        }
        return expr;
      })
      ..orderBy([
        (b) => OrderingTerm(expression: b.date, mode: OrderingMode.desc),
        (b) => OrderingTerm(expression: b.number, mode: OrderingMode.desc),
      ]);
    return query2.get();
  }

  Future<void> upsertBudget(BudgetsTableCompanion data) {
    return into(budgetsTable).insertOnConflictUpdate(data);
  }

  Future<void> upsertItem(BudgetItemsTableCompanion data) {
    return into(budgetItemsTable).insertOnConflictUpdate(data);
  }

  Future<void> upsertItems(List<BudgetItemsTableCompanion> items) async {
    await batch((b) {
      for (final r in items) {
        b.insert(budgetItemsTable, r, mode: InsertMode.insertOrReplace);
      }
    });
  }

  Future<void> upsertBudgets(List<BudgetsTableCompanion> rows) async {
    await batch((b) {
      for (final r in rows) {
        b.insert(budgetsTable, r, mode: InsertMode.insertOrReplace);
      }
    });
  }

  Future<void> hardDeleteBudget(String id) {
    return (delete(budgetsTable)..where((b) => b.id.equals(id))).go();
  }

  Future<void> deleteItemsForBudget(String budgetId) {
    return (delete(budgetItemsTable)..where((i) => i.budgetId.equals(budgetId))).go();
  }

  Future<void> hardDeleteItem(String id) {
    return (delete(budgetItemsTable)..where((i) => i.id.equals(id))).go();
  }

  Future<int> maxNumberForUser(String userId) async {
    final row = await (selectOnly(budgetsTable)
          ..addColumns([budgetsTable.number.max()])
          ..where(budgetsTable.userId.equals(userId)))
        .getSingleOrNull();
    if (row == null) return 0;
    final value = row.read(budgetsTable.number.max());
    return value ?? 0;
  }

  Future<List<BudgetRow>> allForUser(String userId) => findAllByUser(userId);
  Future<List<BudgetItemRow>> allItems() async {
    return (select(budgetItemsTable)).get();
  }
}

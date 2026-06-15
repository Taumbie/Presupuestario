import 'package:uuid/uuid.dart';

import '../../core/utils/budget_calculator.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/budget_item.dart';
import '../local/database.dart';
import '../local/mappers.dart';
import 'clients_repository.dart';
import 'settings_repository.dart';

class BudgetDraft {
  const BudgetDraft({
    required this.clientId,
    required this.date,
    required this.validityDays,
    required this.executionDays,
    required this.subtotal,
    required this.taxRate,
    required this.materialsNote,
    required this.itemDescriptions,
    this.status = BudgetStatus.draft,
  });

  final String? clientId;
  final DateTime date;
  final int validityDays;
  final int executionDays;
  final int subtotal;
  final double taxRate;
  final String materialsNote;
  final List<String> itemDescriptions;
  final BudgetStatus status;
}

class BudgetsRepository {
  BudgetsRepository({
    required AppDatabase database,
    required SettingsRepository settingsRepository,
    required ClientsRepository clientsRepository,
  })  : _db = database,
        _settings = settingsRepository,
        _clients = clientsRepository;

  final AppDatabase _db;
  final SettingsRepository _settings;
  final ClientsRepository _clients;
  final _uuid = const Uuid();

  Stream<List<Budget>> watchAll(String userId) {
    return _db.budgetsDao.watchAllByUser(userId).map(
          (rows) => rows.map((r) => budgetFromRow(r)).toList(growable: false),
        );
  }

  Future<List<Budget>> findAllWithClient(String userId) async {
    final rows = await _db.budgetsDao.findAllByUser(userId);
    final clients = await _clients.findAll(userId);
    final clientsById = {for (final c in clients) c.id: c};
    return rows
        .map((r) => budgetFromRow(r, client: clientsById[r.clientId]))
        .toList(growable: false);
  }

  Future<List<Budget>> search(String userId, String query) async {
    final rows = await _db.budgetsDao.search(userId, query);
    final clients = await _clients.findAll(userId);
    final clientsById = {for (final c in clients) c.id: c};
    return rows
        .map((r) => budgetFromRow(r, client: clientsById[r.clientId]))
        .toList(growable: false);
  }

  Future<Budget?> findByIdFull(String id) async {
    final result = await _db.budgetsDao.findWithRelations(id);
    if (result == null) return null;
    return budgetFromRow(
      result.budget,
      items: result.items.map(budgetItemFromRow).toList(growable: false),
      client: result.client == null ? null : clientFromRow(result.client!),
    );
  }

  Future<Budget> createFromDraft({
    required String userId,
    required BudgetDraft draft,
  }) async {
    final now = DateTime.now();
    final totals = BudgetCalculator.compute(
      subtotal: draft.subtotal,
      taxRate: draft.taxRate,
    );

    final number = await _settings.reserveNextBudgetNumber(userId);

    final budgetId = _uuid.v4();
    final budget = Budget(
      id: budgetId,
      userId: userId,
      clientId: draft.clientId,
      number: number,
      date: draft.date,
      validityDays: draft.validityDays,
      executionDays: draft.executionDays,
      subtotal: totals.subtotal,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      total: totals.total,
      materialsNote: draft.materialsNote.trim(),
      status: draft.status,
      createdAt: now,
      updatedAt: now,
    );

    final items = <BudgetItem>[];
    for (var i = 0; i < draft.itemDescriptions.length; i++) {
      final text = draft.itemDescriptions[i].trim();
      if (text.isEmpty) continue;
      items.add(BudgetItem(
        id: _uuid.v4(),
        budgetId: budgetId,
        description: text,
        position: i,
        createdAt: now,
      ));
    }

    await _db.transaction(() async {
      await _db.budgetsDao.upsertBudget(budgetToCompanion(budget));
      await _db.budgetsDao.upsertItems(
        items.map((i) => budgetItemToCompanion(i)).toList(),
      );
    });

    return budget.copyWith(items: items);
  }

  Future<Budget> updateFromDraft({
    required Budget current,
    required BudgetDraft draft,
  }) async {
    final now = DateTime.now();
    final totals = BudgetCalculator.compute(
      subtotal: draft.subtotal,
      taxRate: draft.taxRate,
    );
    final updated = current.copyWith(
      clientId: draft.clientId,
      date: draft.date,
      validityDays: draft.validityDays,
      executionDays: draft.executionDays,
      subtotal: totals.subtotal,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      total: totals.total,
      materialsNote: draft.materialsNote.trim(),
      status: draft.status,
      updatedAt: now,
    );

    final newItems = <BudgetItem>[];
    for (var i = 0; i < draft.itemDescriptions.length; i++) {
      final text = draft.itemDescriptions[i].trim();
      if (text.isEmpty) continue;
      newItems.add(BudgetItem(
        id: _uuid.v4(),
        budgetId: current.id,
        description: text,
        position: i,
        createdAt: now,
      ));
    }

    await _db.transaction(() async {
      await _db.budgetsDao.upsertBudget(budgetToCompanion(updated));
      await _db.budgetsDao.deleteItemsForBudget(current.id);
      await _db.budgetsDao.upsertItems(
        newItems.map((i) => budgetItemToCompanion(i)).toList(),
      );
    });

    return updated.copyWith(items: newItems);
  }

  Future<void> delete(String id) async {
    await _db.transaction(() async {
      await _db.budgetsDao.deleteItemsForBudget(id);
      await _db.budgetsDao.hardDeleteBudget(id);
    });
  }

  Future<Budget> duplicate({
    required String userId,
    required Budget source,
  }) async {
    final draft = BudgetDraft(
      clientId: source.clientId,
      date: DateTime.now(),
      validityDays: source.validityDays,
      executionDays: source.executionDays,
      subtotal: source.subtotal,
      taxRate: source.taxRate,
      materialsNote: source.materialsNote,
      itemDescriptions: source.items.map((i) => i.description).toList(),
      status: BudgetStatus.draft,
    );
    return createFromDraft(userId: userId, draft: draft);
  }

  Future<List<Budget>> findByClient(String clientId) async {
    final rows = await _db.budgetsDao.findByClient(clientId);
    return rows.map((r) => budgetFromRow(r)).toList(growable: false);
  }
}

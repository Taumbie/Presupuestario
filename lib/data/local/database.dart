import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

import 'daos/budgets_dao.dart';
import 'daos/clients_dao.dart';
import 'daos/settings_dao.dart';
import 'tables/budget_items_table.dart';
import 'tables/budgets_table.dart';
import 'tables/clients_table.dart';
import 'tables/user_settings_table.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    UserSettingsTable,
    ClientsTable,
    BudgetsTable,
    BudgetItemsTable,
  ],
  daos: [
    SettingsDao,
    ClientsDao,
    BudgetsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_clients_user ON clients(user_id)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_clients_name ON clients(name)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_budgets_user_date ON budgets(user_id, date DESC)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_budgets_user_number ON budgets(user_id, number)');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_budget_items_budget ON budget_items(budget_id, position)');
        },
      );

  static QueryExecutor _openConnection() {
    if (kIsWeb) {
      return driftDatabase(
        name: 'presupuestario',
        web: DriftWebOptions(
          sqlite3Wasm: Uri.parse('sqlite3.wasm'),
          driftWorker: Uri.parse('drift_worker.dart.js'),
        ),
      );
    }
    return driftDatabase(name: 'presupuestario');
  }
}

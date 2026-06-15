import 'package:drift/drift.dart';

@DataClassName('BudgetItemRow')
class BudgetItemsTable extends Table {
  @override
  String get tableName => 'budget_items';

  TextColumn get id => text()();
  TextColumn get budgetId => text()();
  TextColumn get description => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

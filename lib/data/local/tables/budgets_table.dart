import 'package:drift/drift.dart';

@DataClassName('BudgetRow')
class BudgetsTable extends Table {
  @override
  String get tableName => 'budgets';

  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get clientId => text().nullable()();
  IntColumn get number => integer()();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  IntColumn get validityDays => integer().withDefault(const Constant(5))();
  IntColumn get executionDays => integer().withDefault(const Constant(3))();
  IntColumn get subtotal => integer().withDefault(const Constant(0))();
  RealColumn get taxRate => real().withDefault(const Constant(0.19))();
  IntColumn get taxAmount => integer().withDefault(const Constant(0))();
  IntColumn get total => integer().withDefault(const Constant(0))();
  TextColumn get materialsNote => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('draft'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

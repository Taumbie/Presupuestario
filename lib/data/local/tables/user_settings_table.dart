import 'package:drift/drift.dart';

@DataClassName('UserSettingsRow')
class UserSettingsTable extends Table {
  @override
  String get tableName => 'user_settings';

  TextColumn get userId => text()();
  TextColumn get businessName => text().withDefault(const Constant('Mi Negocio'))();
  TextColumn get contactName => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  RealColumn get defaultTaxRate => real().withDefault(const Constant(0.19))();
  IntColumn get defaultValidityDays => integer().withDefault(const Constant(5))();
  IntColumn get defaultExecutionDays => integer().withDefault(const Constant(3))();
  IntColumn get nextBudgetNumber => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {userId};
}

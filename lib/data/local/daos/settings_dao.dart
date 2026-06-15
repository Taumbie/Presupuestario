import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/user_settings_table.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [UserSettingsTable])
class SettingsDao extends DatabaseAccessor<AppDatabase> with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Stream<UserSettingsRow?> watchByUser(String userId) {
    return (select(userSettingsTable)..where((s) => s.userId.equals(userId)))
        .watchSingleOrNull();
  }

  Future<UserSettingsRow?> findByUser(String userId) {
    return (select(userSettingsTable)..where((s) => s.userId.equals(userId)))
        .getSingleOrNull();
  }

  Future<UserSettingsRow?> findAny() {
    return (select(userSettingsTable)..limit(1)).getSingleOrNull();
  }

  Future<void> upsert(UserSettingsTableCompanion data) {
    return into(userSettingsTable).insertOnConflictUpdate(data);
  }

  Future<int> reserveNextBudgetNumber(String userId) async {
    return transaction(() async {
      final row = await findByUser(userId);
      final current = row?.nextBudgetNumber ?? 1;
      await (update(userSettingsTable)..where((s) => s.userId.equals(userId))).write(
        UserSettingsTableCompanion(
          nextBudgetNumber: Value(current + 1),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return current;
    });
  }

  Future<void> deleteAll() {
    return delete(userSettingsTable).go();
  }
}

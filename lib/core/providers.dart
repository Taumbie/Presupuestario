import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database.dart';
import '../data/repositories/budgets_repository.dart';
import '../data/repositories/clients_repository.dart';
import '../data/repositories/settings_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(database: ref.watch(appDatabaseProvider));
});

final clientsRepositoryProvider = Provider<ClientsRepository>((ref) {
  return ClientsRepository(database: ref.watch(appDatabaseProvider));
});

final budgetsRepositoryProvider = Provider<BudgetsRepository>((ref) {
  return BudgetsRepository(
    database: ref.watch(appDatabaseProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
    clientsRepository: ref.watch(clientsRepositoryProvider),
  );
});

class CurrentUserIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    Future.microtask(_load);
    return null;
  }

  Future<void> _load() async {
    final settings = await ref.read(settingsRepositoryProvider).findAny();
    state = settings?.userId;
  }

  Future<void> reload() async {
    state = null;
    await _load();
  }
}

final currentUserIdProvider = NotifierProvider<CurrentUserIdNotifier, String?>(
  CurrentUserIdNotifier.new,
);

import 'package:uuid/uuid.dart';

import '../../core/env.dart';
import '../../domain/models/user_settings.dart';
import '../local/database.dart';
import '../local/mappers.dart';

class SettingsRepository {
  SettingsRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;
  final _uuid = const Uuid();

  Stream<UserSettings?> watchById(String userId) {
    return _db.settingsDao.watchByUser(userId).map(
          (row) => row == null ? null : userSettingsFromRow(row),
        );
  }

  Future<UserSettings?> findById(String userId) async {
    final row = await _db.settingsDao.findByUser(userId);
    return row == null ? null : userSettingsFromRow(row);
  }

  Future<UserSettings?> findAny() async {
    final row = await _db.settingsDao.findAny();
    return row == null ? null : userSettingsFromRow(row);
  }

  Future<UserSettings> create({
    required String businessName,
    String? contactName,
    String? phone,
    String? email,
    String? address,
  }) async {
    final now = DateTime.now();
    final userId = _uuid.v4();
    final settings = UserSettings(
      userId: userId,
      businessName: businessName.trim().isEmpty ? 'Mi Negocio' : businessName.trim(),
      contactName: _emptyToNull(contactName),
      phone: _emptyToNull(phone),
      email: _emptyToNull(email),
      address: _emptyToNull(address),
      defaultTaxRate: Env.defaultTaxRate,
      defaultValidityDays: Env.defaultValidityDays,
      defaultExecutionDays: Env.defaultExecutionDays,
      nextBudgetNumber: 1,
      createdAt: now,
      updatedAt: now,
    );
    await _db.settingsDao.upsert(userSettingsToCompanion(settings));
    return settings;
  }

  Future<void> save(UserSettings settings) async {
    final updated = settings.copyWith(updatedAt: DateTime.now());
    await _db.settingsDao.upsert(userSettingsToCompanion(updated));
  }

  Future<int> reserveNextBudgetNumber(String userId) {
    return _db.settingsDao.reserveNextBudgetNumber(userId);
  }

  String? _emptyToNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

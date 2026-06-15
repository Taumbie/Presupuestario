import 'package:uuid/uuid.dart';

import '../../domain/models/client.dart';
import '../local/database.dart';
import '../local/mappers.dart';

class ClientsRepository {
  ClientsRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;
  final _uuid = const Uuid();

  Stream<List<Client>> watchAll(String userId) {
    return _db.clientsDao
        .watchAllByUser(userId)
        .map((rows) => rows.map(clientFromRow).toList(growable: false));
  }

  Future<List<Client>> findAll(String userId) async {
    final rows = await _db.clientsDao.findAllByUser(userId);
    return rows.map(clientFromRow).toList(growable: false);
  }

  Future<Client?> findById(String id) async {
    final row = await _db.clientsDao.findById(id);
    return row == null ? null : clientFromRow(row);
  }

  Future<List<Client>> search(String userId, String query) async {
    if (query.trim().isEmpty) return findAll(userId);
    final rows = await _db.clientsDao.search(userId, query);
    return rows.map(clientFromRow).toList(growable: false);
  }

  Future<Client> create({
    required String userId,
    required String name,
    String? phone,
    String? email,
    String? address,
    String? notes,
  }) async {
    final now = DateTime.now();
    final client = Client(
      id: _uuid.v4(),
      userId: userId,
      name: name.trim(),
      phone: _emptyToNull(phone),
      email: _emptyToNull(email),
      address: _emptyToNull(address),
      notes: _emptyToNull(notes),
      createdAt: now,
      updatedAt: now,
    );
    await _db.clientsDao.upsert(clientToCompanion(client));
    return client;
  }

  Future<Client> update(Client client) async {
    final updated = client.copyWith(updatedAt: DateTime.now());
    await _db.clientsDao.upsert(clientToCompanion(updated));
    return updated;
  }

  Future<void> delete(String id) async {
    await _db.clientsDao.hardDelete(id);
  }

  String? _emptyToNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/clients_table.dart';

part 'clients_dao.g.dart';

@DriftAccessor(tables: [ClientsTable])
class ClientsDao extends DatabaseAccessor<AppDatabase> with _$ClientsDaoMixin {
  ClientsDao(super.db);

  Stream<List<ClientRow>> watchAllByUser(String userId) {
    return (select(clientsTable)
          ..where((c) => c.userId.equals(userId))
          ..orderBy([(c) => OrderingTerm(expression: c.name)]))
        .watch();
  }

  Future<List<ClientRow>> findAllByUser(String userId) {
    return (select(clientsTable)
          ..where((c) => c.userId.equals(userId))
          ..orderBy([(c) => OrderingTerm(expression: c.name)]))
        .get();
  }

  Future<ClientRow?> findById(String id) {
    return (select(clientsTable)..where((c) => c.id.equals(id))).getSingleOrNull();
  }

  Future<List<ClientRow>> search(String userId, String query) {
    final like = '%${query.trim()}%';
    return (select(clientsTable)
          ..where((c) =>
              c.userId.equals(userId) &
              (c.name.like(like) |
                  c.phone.like(like) |
                  c.email.like(like) |
                  c.address.like(like)))
          ..orderBy([(c) => OrderingTerm(expression: c.name)]))
        .get();
  }

  Future<void> upsert(ClientsTableCompanion data) {
    return into(clientsTable).insertOnConflictUpdate(data);
  }

  Future<void> upsertAll(List<ClientsTableCompanion> rows) async {
    await batch((b) {
      for (final r in rows) {
        b.insert(clientsTable, r, mode: InsertMode.insertOrReplace);
      }
    });
  }

  Future<void> hardDelete(String id) {
    return (delete(clientsTable)..where((c) => c.id.equals(id))).go();
  }

  Future<void> deleteAllForUser(String userId) {
    return (delete(clientsTable)..where((c) => c.userId.equals(userId))).go();
  }
}

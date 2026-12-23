import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/split_bill_participants_table.dart';
import '../tables/split_bills_table.dart';
import '../tables/sync_columns.dart';

part 'split_bills_dao.g.dart';

@DriftAccessor(tables: [SplitBills, SplitBillParticipants])
class SplitBillsDao extends DatabaseAccessor<AppDatabase>
    with _$SplitBillsDaoMixin {
  SplitBillsDao(super.db);

  Stream<List<SplitBill>> watchAll() {
    return (select(splitBills)
          ..where((s) => s.deletedAt.isNull())
          ..orderBy([(s) => OrderingTerm.desc(s.occurredAt)]))
        .watch();
  }

  Stream<SplitBill?> watchById(String id) {
    return (select(splitBills)
          ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
        .watchSingleOrNull();
  }

  Future<SplitBill?> getById(String id) {
    return (select(splitBills)
          ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Future<int> insertSplitBill(SplitBillsCompanion entry) {
    return into(splitBills).insert(entry);
  }

  Future<bool> updateSplitBill(SplitBillsCompanion entry) {
    return update(splitBills).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now();
    return (update(splitBills)..where((s) => s.id.equals(id))).write(
      SplitBillsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }

  Stream<List<SplitBillParticipant>> watchParticipants(String billId) {
    return (select(splitBillParticipants)
          ..where(
            (p) => p.splitBillId.equals(billId) & p.deletedAt.isNull(),
          ))
        .watch();
  }

  Future<int> insertParticipant(SplitBillParticipantsCompanion entry) {
    return into(splitBillParticipants).insert(entry);
  }

  Future<SplitBillParticipant?> getParticipantById(String id) {
    return (select(splitBillParticipants)
          ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Future<int> setParticipantPaid({
    required String id,
    required bool isPaid,
  }) {
    final now = DateTime.now().toUtc();
    return (update(splitBillParticipants)..where((p) => p.id.equals(id))).write(
      SplitBillParticipantsCompanion(
        isPaid: Value(isPaid),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

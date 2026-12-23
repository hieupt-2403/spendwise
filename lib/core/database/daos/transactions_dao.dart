import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_columns.dart';
import '../tables/transactions_table.dart';

part 'transactions_dao.g.dart';

@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

  Stream<List<Transaction>> watchAll({String? walletId}) {
    final query = select(transactions)
      ..where((t) {
        final notDeleted = t.deletedAt.isNull();
        if (walletId == null) return notDeleted;
        return notDeleted &
            (t.walletId.equals(walletId) | t.toWalletId.equals(walletId));
      })
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    return query.watch();
  }

  Future<int> insertTransaction(TransactionsCompanion entry) {
    return into(transactions).insert(entry);
  }

  Future<bool> updateTransaction(TransactionsCompanion entry) {
    return update(transactions).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now();
    return (update(transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

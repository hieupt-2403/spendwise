import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_columns.dart';
import '../tables/transactions_table.dart';
import '../tables/wallets_table.dart';

part 'wallets_dao.g.dart';

@DriftAccessor(tables: [Wallets, Transactions])
class WalletsDao extends DatabaseAccessor<AppDatabase>
    with _$WalletsDaoMixin {
  WalletsDao(super.db);

  Stream<List<Wallet>> watchAll({bool includeArchived = false}) {
    final query = select(wallets)
      ..where((w) {
        final notDeleted = w.deletedAt.isNull();
        return includeArchived
            ? notDeleted
            : notDeleted & w.isArchived.equals(false);
      })
      ..orderBy([
        (w) => OrderingTerm.asc(w.sortOrder),
        (w) => OrderingTerm.asc(w.createdAt),
      ]);
    return query.watch();
  }

  Future<Wallet?> getById(String id) {
    return (select(wallets)
          ..where((w) => w.id.equals(id) & w.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Future<int> insertWallet(WalletsCompanion entry) {
    return into(wallets).insert(entry);
  }

  Future<bool> updateWallet(WalletsCompanion entry) {
    return update(wallets).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now();
    return (update(wallets)..where((w) => w.id.equals(id))).write(
      WalletsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }

  /// Tính số dư hiện tại = `initial_balance` + tổng biến động giao dịch chưa xóa.
  Future<int> computeBalance(String walletId) async {
    final wallet = await getById(walletId);
    if (wallet == null) return 0;

    final txList = await (select(transactions)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                (t.walletId.equals(walletId) | t.toWalletId.equals(walletId)),
          ))
        .get();

    return _foldBalance(wallet.initialBalance, walletId, txList);
  }

  /// Theo dõi số dư ví theo thời gian thực.
  Stream<int> watchBalance(String walletId) {
    final walletStream = (select(wallets)
          ..where((w) => w.id.equals(walletId) & w.deletedAt.isNull()))
        .watchSingleOrNull();

    return walletStream.asyncExpand((wallet) {
      if (wallet == null) return Stream.value(0);
      final txStream = (select(transactions)
            ..where(
              (t) =>
                  t.deletedAt.isNull() &
                  (t.walletId.equals(walletId) |
                      t.toWalletId.equals(walletId)),
            ))
          .watch();
      return txStream.map(
        (txList) => _foldBalance(wallet.initialBalance, walletId, txList),
      );
    });
  }

  int _foldBalance(
    int initialBalance,
    String walletId,
    List<Transaction> txList,
  ) {
    var balance = initialBalance;
    for (final tx in txList) {
      switch (tx.type) {
        case 'income':
          if (tx.walletId == walletId) balance += tx.amount;
        case 'expense':
          if (tx.walletId == walletId) balance -= tx.amount;
        case 'transfer':
          if (tx.walletId == walletId) balance -= tx.amount;
          if (tx.toWalletId == walletId) balance += tx.amount;
      }
    }
    return balance;
  }
}

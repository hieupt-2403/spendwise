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

  /// Kiểm tra ví có bất kỳ giao dịch nào liên kết (kể cả đã soft delete) để bảo toàn khóa ngoại.
  Future<bool> hasTransactions(String walletId) async {
    final row = await (select(transactions)
          ..where(
            (t) => t.walletId.equals(walletId) | t.toWalletId.equals(walletId),
          )
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  /// Theo dõi toàn bộ giao dịch (gồm cả `deletedAt != null`) để tính số dư & kiểm tra `hasTransactions` trong 1 truy vấn.
  Stream<List<Transaction>> watchAllTransactionsForBalance() {
    return select(transactions).watch();
  }

  /// Đếm số lượng ví đang hoạt động (chưa lưu trữ, chưa xóa mềm).
  Future<int> countActive() async {
    final rows = await (select(wallets)
          ..where((w) => w.deletedAt.isNull() & w.isArchived.equals(false)))
        .get();
    return rows.length;
  }

  Future<int> archiveWallet(String id) {
    final now = DateTime.now();
    return (update(wallets)..where((w) => w.id.equals(id))).write(
      WalletsCompanion(
        isArchived: const Value(true),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }

  Future<int> restoreWallet(String id) {
    final now = DateTime.now();
    return (update(wallets)..where((w) => w.id.equals(id))).write(
      WalletsCompanion(
        isArchived: const Value(false),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }

  /// Cập nhật hàng loạt thứ tự sắp xếp ví trong một transaction.
  Future<void> reorderWallets(List<String> orderedIds) async {
    final now = DateTime.now();
    await transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (update(wallets)..where((w) => w.id.equals(orderedIds[i]))).write(
          WalletsCompanion(
            sortOrder: Value(i),
            updatedAt: Value(now),
            syncStatus: const Value(SyncStatus.pending),
          ),
        );
      }
    });
  }

  /// Tính số dư hiện tại = `initial_balance` + tổng biến động giao dịch chưa xóa
  /// - tổng các khoản nạp vào mục tiêu tiết kiệm từ ví này.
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

    final contributions = await (db.select(db.savingGoalContributions)
          ..where(
            (c) => c.deletedAt.isNull() & c.walletId.equals(walletId),
          ))
        .get();

    var contributedTotal = 0;
    for (final c in contributions) {
      contributedTotal += c.amount;
    }

    return _foldBalance(wallet.initialBalance, walletId, txList) -
        contributedTotal;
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

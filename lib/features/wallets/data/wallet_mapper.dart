import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../domain/wallet_model.dart';

/// Ánh xạ giữa bảng Drift (`Wallet` / `WalletsCompanion`) và domain `WalletModel`.
abstract final class WalletMapper {
  static WalletModel toDomain(Wallet row) {
    return WalletModel(
      id: row.id,
      userId: row.userId,
      name: row.name,
      type: WalletType.fromDb(row.type),
      initialBalance: row.initialBalance,
      colorHex: row.color,
      iconKey: row.icon,
      isArchived: row.isArchived,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }

  static WalletsCompanion toCompanion(
    WalletModel model, {
    SyncStatus syncStatus = SyncStatus.pending,
  }) {
    return WalletsCompanion(
      id: Value(model.id),
      userId: Value(model.userId),
      name: Value(model.name),
      type: Value(model.type.dbValue),
      initialBalance: Value(model.initialBalance),
      color: Value(model.colorHex),
      icon: Value(model.iconKey),
      isArchived: Value(model.isArchived),
      sortOrder: Value(model.sortOrder),
      createdAt: Value(model.createdAt),
      updatedAt: Value(model.updatedAt),
      deletedAt: Value(model.deletedAt),
      syncStatus: Value(syncStatus),
    );
  }

  static WalletTransactionEntry toTransactionEntry(Transaction tx) {
    return WalletTransactionEntry(
      type: tx.type,
      amount: tx.amount,
      walletId: tx.walletId,
      toWalletId: tx.toWalletId,
      isDeleted: tx.deletedAt != null,
    );
  }
}

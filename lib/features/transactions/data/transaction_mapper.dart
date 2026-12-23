import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../domain/transaction_model.dart';

/// Ánh xạ dữ liệu giữa bản ghi Drift `Transaction` và domain model [TransactionModel].
abstract final class TransactionMapper {
  static TransactionModel fromRow(Transaction row) {
    return TransactionModel(
      id: row.id,
      userId: row.userId,
      type: TransactionType.fromDbValue(row.type),
      amount: row.amount,
      walletId: row.walletId,
      toWalletId: row.toWalletId,
      categoryId: row.categoryId,
      note: row.note,
      occurredAt: row.occurredAt.toUtc(),
      attachmentPath: row.attachmentPath,
      source: TransactionSource.fromDbValue(row.source),
      recurringRuleId: row.recurringRuleId,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
      deletedAt: row.deletedAt?.toUtc(),
    );
  }

  static TransactionsCompanion toInsertCompanion({
    required String id,
    String? userId,
    required TransactionType type,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    String? note,
    required DateTime occurredAt,
    String? attachmentPath,
    TransactionSource source = TransactionSource.manual,
    String? recurringRuleId,
    required DateTime nowUtc,
  }) {
    return TransactionsCompanion.insert(
      id: id,
      userId: Value(userId),
      type: type.dbValue,
      amount: amount,
      walletId: walletId,
      toWalletId: Value(toWalletId),
      categoryId: Value(categoryId),
      note: Value(note),
      occurredAt: occurredAt.toUtc(),
      attachmentPath: Value(attachmentPath),
      source: Value(source.dbValue),
      recurringRuleId: Value(recurringRuleId),
      createdAt: Value(nowUtc),
      updatedAt: Value(nowUtc),
      syncStatus: const Value(SyncStatus.pending),
    );
  }

  static TransactionsCompanion toUpdateCompanion({
    required Transaction existing,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    String? note,
    required DateTime occurredAt,
    String? attachmentPath,
    required DateTime nowUtc,
  }) {
    return TransactionsCompanion(
      id: Value(existing.id),
      userId: Value(existing.userId),
      // Khóa cố định loại giao dịch khi sửa.
      type: Value(existing.type),
      amount: Value(amount),
      walletId: Value(walletId),
      toWalletId: Value(toWalletId),
      categoryId: Value(categoryId),
      note: Value(note),
      occurredAt: Value(occurredAt.toUtc()),
      attachmentPath: Value(attachmentPath),
      source: Value(existing.source),
      recurringRuleId: Value(existing.recurringRuleId),
      createdAt: Value(existing.createdAt),
      updatedAt: Value(nowUtc),
      deletedAt: Value(existing.deletedAt),
      syncStatus: const Value(SyncStatus.pending),
      lastSyncedAt: Value(existing.lastSyncedAt),
    );
  }
}

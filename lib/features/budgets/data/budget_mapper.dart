import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../domain/budget_model.dart';

abstract final class BudgetMapper {
  static BudgetModel fromRow(Budget row) {
    return BudgetModel(
      id: row.id,
      categoryId: row.categoryId,
      amountLimit: row.amountLimit,
      period: row.period,
      startMonth: DateTime(row.startMonth.year, row.startMonth.month, 1),
      alertThresholds: List<int>.unmodifiable(row.alertThresholds),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }

  static BudgetsCompanion toInsertCompanion({
    required String id,
    required String categoryId,
    required int amountLimit,
    required DateTime month,
    required DateTime nowUtc,
  }) {
    final normalizedMonth = DateTime(month.year, month.month, 1);
    return BudgetsCompanion.insert(
      id: id,
      categoryId: categoryId,
      amountLimit: amountLimit,
      period: const Value(BudgetConstraints.defaultPeriod),
      startMonth: normalizedMonth,
      alertThresholds: const Value(BudgetConstraints.defaultAlertThresholds),
      createdAt: Value(nowUtc),
      updatedAt: Value(nowUtc),
      syncStatus: const Value(SyncStatus.pending),
    );
  }

  static BudgetsCompanion toUpdateCompanion({
    required Budget existing,
    required int amountLimit,
    required DateTime nowUtc,
  }) {
    return existing.toCompanion(false).copyWith(
          amountLimit: Value(amountLimit),
          updatedAt: Value(nowUtc),
          syncStatus: const Value(SyncStatus.pending),
        );
  }
}

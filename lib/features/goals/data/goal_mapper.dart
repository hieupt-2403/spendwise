import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../domain/goal_model.dart';

abstract final class GoalMapper {
  static SavingGoalModel fromGoalRow(SavingGoal row) {
    return SavingGoalModel(
      id: row.id,
      name: row.name,
      targetAmount: row.targetAmount,
      currentAmount: row.currentAmount,
      targetDate: row.targetDate,
      iconKey: row.icon,
      colorHex: row.color,
      isCompleted: row.isCompleted,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }

  static SavingGoalContributionModel fromContributionRow(
    SavingGoalContribution row,
  ) {
    return SavingGoalContributionModel(
      id: row.id,
      goalId: row.goalId,
      walletId: row.walletId,
      amount: row.amount,
      contributedAt: row.contributedAt,
      note: row.note,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }

  static SavingGoalsCompanion toGoalInsertCompanion({
    required String id,
    required String name,
    required int targetAmount,
    DateTime? targetDate,
    required String iconKey,
    required String colorHex,
    required DateTime nowUtc,
  }) {
    return SavingGoalsCompanion.insert(
      id: id,
      name: name,
      targetAmount: targetAmount,
      currentAmount: const Value(0),
      targetDate: Value(targetDate?.toUtc()),
      icon: iconKey,
      color: colorHex,
      isCompleted: const Value(false),
      createdAt: Value(nowUtc),
      updatedAt: Value(nowUtc),
      syncStatus: const Value(SyncStatus.pending),
    );
  }

  static SavingGoalContributionsCompanion toContributionInsertCompanion({
    required String id,
    required String goalId,
    String? walletId,
    required int amount,
    required DateTime contributedAt,
    String? note,
    required DateTime nowUtc,
  }) {
    return SavingGoalContributionsCompanion.insert(
      id: id,
      goalId: goalId,
      walletId: Value(walletId),
      amount: amount,
      contributedAt: contributedAt.toUtc(),
      note: Value(note),
      createdAt: Value(nowUtc),
      updatedAt: Value(nowUtc),
      syncStatus: const Value(SyncStatus.pending),
    );
  }
}

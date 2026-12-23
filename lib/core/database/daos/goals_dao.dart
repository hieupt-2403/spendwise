import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/saving_goal_contributions_table.dart';
import '../tables/saving_goals_table.dart';
import '../tables/sync_columns.dart';

part 'goals_dao.g.dart';

@DriftAccessor(tables: [SavingGoals, SavingGoalContributions])
class GoalsDao extends DatabaseAccessor<AppDatabase> with _$GoalsDaoMixin {
  GoalsDao(super.db);

  Stream<List<SavingGoal>> watchAll() {
    return (select(savingGoals)
          ..where((g) => g.deletedAt.isNull())
          ..orderBy([(g) => OrderingTerm.asc(g.createdAt)]))
        .watch();
  }

  Future<int> insertGoal(SavingGoalsCompanion entry) {
    return into(savingGoals).insert(entry);
  }

  Future<bool> updateGoal(SavingGoalsCompanion entry) {
    return update(savingGoals).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now();
    return (update(savingGoals)..where((g) => g.id.equals(id))).write(
      SavingGoalsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }

  Stream<List<SavingGoalContribution>> watchContributions(String goalId) {
    return (select(savingGoalContributions)
          ..where((c) => c.goalId.equals(goalId) & c.deletedAt.isNull())
          ..orderBy([(c) => OrderingTerm.desc(c.contributedAt)]))
        .watch();
  }

  Future<int> insertContribution(SavingGoalContributionsCompanion entry) {
    return into(savingGoalContributions).insert(entry);
  }
}

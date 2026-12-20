// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'goals_dao.dart';

// ignore_for_file: type=lint
mixin _$GoalsDaoMixin on DatabaseAccessor<AppDatabase> {
  $SavingGoalsTable get savingGoals => attachedDatabase.savingGoals;
  $WalletsTable get wallets => attachedDatabase.wallets;
  $SavingGoalContributionsTable get savingGoalContributions =>
      attachedDatabase.savingGoalContributions;
  GoalsDaoManager get managers => GoalsDaoManager(this);
}

class GoalsDaoManager {
  final _$GoalsDaoMixin _db;
  GoalsDaoManager(this._db);
  $$SavingGoalsTableTableManager get savingGoals =>
      $$SavingGoalsTableTableManager(_db.attachedDatabase, _db.savingGoals);
  $$WalletsTableTableManager get wallets =>
      $$WalletsTableTableManager(_db.attachedDatabase, _db.wallets);
  $$SavingGoalContributionsTableTableManager get savingGoalContributions =>
      $$SavingGoalContributionsTableTableManager(
        _db.attachedDatabase,
        _db.savingGoalContributions,
      );
}

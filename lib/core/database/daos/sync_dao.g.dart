// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_dao.dart';

// ignore_for_file: type=lint
mixin _$SyncDaoMixin on DatabaseAccessor<AppDatabase> {
  $ProfilesTable get profiles => attachedDatabase.profiles;
  $WalletsTable get wallets => attachedDatabase.wallets;
  $CategoriesTable get categories => attachedDatabase.categories;
  $RecurringRulesTable get recurringRules => attachedDatabase.recurringRules;
  $TransactionsTable get transactions => attachedDatabase.transactions;
  $BudgetsTable get budgets => attachedDatabase.budgets;
  $SavingGoalsTable get savingGoals => attachedDatabase.savingGoals;
  $SavingGoalContributionsTable get savingGoalContributions =>
      attachedDatabase.savingGoalContributions;
  $SplitBillsTable get splitBills => attachedDatabase.splitBills;
  $SplitBillParticipantsTable get splitBillParticipants =>
      attachedDatabase.splitBillParticipants;
  $AiChatMessagesTable get aiChatMessages => attachedDatabase.aiChatMessages;
  $AppSettingsTable get appSettings => attachedDatabase.appSettings;
  SyncDaoManager get managers => SyncDaoManager(this);
}

class SyncDaoManager {
  final _$SyncDaoMixin _db;
  SyncDaoManager(this._db);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db.attachedDatabase, _db.profiles);
  $$WalletsTableTableManager get wallets =>
      $$WalletsTableTableManager(_db.attachedDatabase, _db.wallets);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$RecurringRulesTableTableManager get recurringRules =>
      $$RecurringRulesTableTableManager(
        _db.attachedDatabase,
        _db.recurringRules,
      );
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db.attachedDatabase, _db.transactions);
  $$BudgetsTableTableManager get budgets =>
      $$BudgetsTableTableManager(_db.attachedDatabase, _db.budgets);
  $$SavingGoalsTableTableManager get savingGoals =>
      $$SavingGoalsTableTableManager(_db.attachedDatabase, _db.savingGoals);
  $$SavingGoalContributionsTableTableManager get savingGoalContributions =>
      $$SavingGoalContributionsTableTableManager(
        _db.attachedDatabase,
        _db.savingGoalContributions,
      );
  $$SplitBillsTableTableManager get splitBills =>
      $$SplitBillsTableTableManager(_db.attachedDatabase, _db.splitBills);
  $$SplitBillParticipantsTableTableManager get splitBillParticipants =>
      $$SplitBillParticipantsTableTableManager(
        _db.attachedDatabase,
        _db.splitBillParticipants,
      );
  $$AiChatMessagesTableTableManager get aiChatMessages =>
      $$AiChatMessagesTableTableManager(
        _db.attachedDatabase,
        _db.aiChatMessages,
      );
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db.attachedDatabase, _db.appSettings);
}

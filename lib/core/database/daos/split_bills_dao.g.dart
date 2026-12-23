// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'split_bills_dao.dart';

// ignore_for_file: type=lint
mixin _$SplitBillsDaoMixin on DatabaseAccessor<AppDatabase> {
  $WalletsTable get wallets => attachedDatabase.wallets;
  $CategoriesTable get categories => attachedDatabase.categories;
  $RecurringRulesTable get recurringRules => attachedDatabase.recurringRules;
  $TransactionsTable get transactions => attachedDatabase.transactions;
  $SplitBillsTable get splitBills => attachedDatabase.splitBills;
  $SplitBillParticipantsTable get splitBillParticipants =>
      attachedDatabase.splitBillParticipants;
  SplitBillsDaoManager get managers => SplitBillsDaoManager(this);
}

class SplitBillsDaoManager {
  final _$SplitBillsDaoMixin _db;
  SplitBillsDaoManager(this._db);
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
  $$SplitBillsTableTableManager get splitBills =>
      $$SplitBillsTableTableManager(_db.attachedDatabase, _db.splitBills);
  $$SplitBillParticipantsTableTableManager get splitBillParticipants =>
      $$SplitBillParticipantsTableTableManager(
        _db.attachedDatabase,
        _db.splitBillParticipants,
      );
}

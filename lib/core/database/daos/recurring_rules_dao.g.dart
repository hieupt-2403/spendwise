// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_rules_dao.dart';

// ignore_for_file: type=lint
mixin _$RecurringRulesDaoMixin on DatabaseAccessor<AppDatabase> {
  $WalletsTable get wallets => attachedDatabase.wallets;
  $CategoriesTable get categories => attachedDatabase.categories;
  $RecurringRulesTable get recurringRules => attachedDatabase.recurringRules;
  RecurringRulesDaoManager get managers => RecurringRulesDaoManager(this);
}

class RecurringRulesDaoManager {
  final _$RecurringRulesDaoMixin _db;
  RecurringRulesDaoManager(this._db);
  $$WalletsTableTableManager get wallets =>
      $$WalletsTableTableManager(_db.attachedDatabase, _db.wallets);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$RecurringRulesTableTableManager get recurringRules =>
      $$RecurringRulesTableTableManager(
        _db.attachedDatabase,
        _db.recurringRules,
      );
}

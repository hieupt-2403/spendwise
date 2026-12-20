import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'sync_columns.dart';
import 'wallets_table.dart';

/// Bảng quy tắc giao dịch định kỳ (`daily`, `weekly`, `monthly`).
class RecurringRules extends Table with SyncableTableMixin {
  TextColumn get type => text()();
  IntColumn get amount => integer()();
  TextColumn get walletId => text().references(Wallets, #id)();
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get note => text().nullable()();
  TextColumn get frequency => text()();
  IntColumn get interval => integer().withDefault(const Constant(1))();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  DateTimeColumn get nextRunAt => dateTime()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => [
        "CHECK (type IN ('income', 'expense'))",
        'CHECK (amount > 0)',
        "CHECK (frequency IN ('daily', 'weekly', 'monthly'))",
        'CHECK ("interval" > 0)',
      ];
}

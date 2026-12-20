import 'package:drift/drift.dart';

import 'saving_goals_table.dart';
import 'sync_columns.dart';
import 'wallets_table.dart';

/// Bảng lịch sử nạp tiền vào mục tiêu tiết kiệm.
class SavingGoalContributions extends Table with SyncableTableMixin {
  TextColumn get goalId => text().references(SavingGoals, #id)();
  TextColumn get walletId => text().nullable().references(Wallets, #id)();
  IntColumn get amount => integer()();
  DateTimeColumn get contributedAt => dateTime()();
  TextColumn get note => text().nullable()();

  @override
  List<String> get customConstraints => [
        'CHECK (amount > 0)',
      ];
}

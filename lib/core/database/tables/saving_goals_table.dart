import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Bảng mục tiêu tiết kiệm.
class SavingGoals extends Table with SyncableTableMixin {
  TextColumn get name => text()();
  IntColumn get targetAmount => integer()();
  IntColumn get currentAmount => integer().withDefault(const Constant(0))();
  DateTimeColumn get targetDate => dateTime().nullable()();
  TextColumn get icon => text()();
  TextColumn get color => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  @override
  List<String> get customConstraints => [
        'CHECK (target_amount > 0)',
        'CHECK (current_amount >= 0)',
      ];
}

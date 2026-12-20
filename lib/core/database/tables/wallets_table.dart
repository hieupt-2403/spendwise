import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Bảng ví tiền (`cash`, `bank`, `e_wallet`).
class Wallets extends Table with SyncableTableMixin {
  TextColumn get name => text()();
  TextColumn get type => text()();
  IntColumn get initialBalance => integer().withDefault(const Constant(0))();
  TextColumn get color => text()();
  TextColumn get icon => text()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (type IN ('cash', 'bank', 'e_wallet'))",
      ];
}

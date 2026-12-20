import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Bảng danh mục thu/chi (`userId == null` là danh mục mặc định hệ thống).
class Categories extends Table with SyncableTableMixin {
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get icon => text()();
  TextColumn get color => text()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (type IN ('income', 'expense'))",
      ];
}

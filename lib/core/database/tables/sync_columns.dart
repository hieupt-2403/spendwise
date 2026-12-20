import 'package:drift/drift.dart';

/// Trạng thái đồng bộ cục bộ của mỗi bản ghi Drift.
enum SyncStatus {
  pending,
  synced,
  conflict,
}

/// Các cột chuẩn dùng chung cho bảng dữ liệu người dùng (offline-first & sync).
mixin SyncableTableMixin on Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus => textEnum<SyncStatus>()
      .withDefault(Constant(SyncStatus.pending.name))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

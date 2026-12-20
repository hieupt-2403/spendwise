import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Bảng hồ sơ người dùng (`id` trùng `auth.users.id` khi đăng nhập Supabase).
class Profiles extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text().nullable()();
  TextColumn get currency => text().withDefault(const Constant('VND'))();
  TextColumn get locale => text().withDefault(const Constant('vi_VN'))();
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

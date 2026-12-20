import 'package:drift/drift.dart';

/// Bảng cấu hình cục bộ (chỉ lưu local; PIN chỉ lưu dạng hash, tuyệt đối không lưu plain text).
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {key};
}

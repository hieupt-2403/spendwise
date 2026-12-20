import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// Bảng lịch sử hội thoại trợ lý AI (`user` / `assistant`).
class AiChatMessages extends Table with SyncableTableMixin {
  TextColumn get role => text()();
  TextColumn get content => text()();

  @override
  List<String> get customConstraints => [
        "CHECK (role IN ('user', 'assistant'))",
      ];
}

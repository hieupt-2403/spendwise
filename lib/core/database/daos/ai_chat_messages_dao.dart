import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/ai_chat_messages_table.dart';
import '../tables/sync_columns.dart';

part 'ai_chat_messages_dao.g.dart';

@DriftAccessor(tables: [AiChatMessages])
class AiChatMessagesDao extends DatabaseAccessor<AppDatabase>
    with _$AiChatMessagesDaoMixin {
  AiChatMessagesDao(super.db);

  Stream<List<AiChatMessage>> watchAll() {
    return (select(aiChatMessages)
          ..where((m) => m.deletedAt.isNull())
          ..orderBy([(m) => OrderingTerm.asc(m.createdAt)]))
        .watch();
  }

  Future<int> insertMessage(AiChatMessagesCompanion entry) {
    return into(aiChatMessages).insert(entry);
  }

  Future<int> softDeleteAll() {
    final now = DateTime.now();
    return (update(aiChatMessages)..where((m) => m.deletedAt.isNull())).write(
      AiChatMessagesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

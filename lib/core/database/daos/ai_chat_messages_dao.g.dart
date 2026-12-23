// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_chat_messages_dao.dart';

// ignore_for_file: type=lint
mixin _$AiChatMessagesDaoMixin on DatabaseAccessor<AppDatabase> {
  $AiChatMessagesTable get aiChatMessages => attachedDatabase.aiChatMessages;
  AiChatMessagesDaoManager get managers => AiChatMessagesDaoManager(this);
}

class AiChatMessagesDaoManager {
  final _$AiChatMessagesDaoMixin _db;
  AiChatMessagesDaoManager(this._db);
  $$AiChatMessagesTableTableManager get aiChatMessages =>
      $$AiChatMessagesTableTableManager(
        _db.attachedDatabase,
        _db.aiChatMessages,
      );
}

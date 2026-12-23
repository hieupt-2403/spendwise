import 'package:drift/drift.dart' show Value;

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/uuid_generator.dart';
import '../domain/ai_assistant_repository.dart';
import '../domain/ai_chat_message_model.dart';

/// Triển khai [AiChatRepository] sử dụng bảng `ai_chat_messages` trong Drift.
class DriftAiChatRepository implements AiChatRepository {
  DriftAiChatRepository(
    this._db, {
    this._currentUserIdGetter,
    this._nowUtcGetter,
  });

  final AppDatabase _db;
  final String? Function()? _currentUserIdGetter;
  final DateTime Function()? _nowUtcGetter;

  @override
  Stream<List<AiChatMessageModel>> watchMessages() {
    return _db.aiChatMessagesDao.watchAll().map(
          (rows) => rows.map(_mapRowToModel).toList(),
        );
  }

  @override
  Future<Result<AiChatMessageModel>> appendMessage({
    required AiChatRole role,
    required String content,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      return const Result.failure(
        AppException(
          message: 'Nội dung tin nhắn không được để trống.',
          type: AppErrorType.validation,
        ),
      );
    }

    try {
      final id = UuidGenerator.v4();
      final nowUtc = (_nowUtcGetter?.call() ?? DateTime.now()).toUtc();
      final userId = _currentUserIdGetter?.call();

      await _db.aiChatMessagesDao.insertMessage(
        AiChatMessagesCompanion.insert(
          id: id,
          userId: Value(userId),
          role: role.dbValue,
          content: trimmed,
          createdAt: Value(nowUtc),
          updatedAt: Value(nowUtc),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      return Result.success(
        AiChatMessageModel(
          id: id,
          userId: userId,
          role: role,
          content: trimmed,
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
      );
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<int>> clearHistory() async {
    try {
      final count = await _db.aiChatMessagesDao.softDeleteAll();
      return Result.success(count);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  AiChatMessageModel _mapRowToModel(AiChatMessage row) {
    return AiChatMessageModel(
      id: row.id,
      userId: row.userId,
      role: AiChatRole.fromDbValue(row.role),
      content: row.content,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }
}

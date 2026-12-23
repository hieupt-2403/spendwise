import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/tables/sync_columns.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/features/ai_assistant/data/drift_ai_chat_repository.dart';
import 'package:spendwise/features/ai_assistant/domain/ai_chat_message_model.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('DriftAiChatRepository', () {
    test('lưu tin nhắn Guest (userId == null) và watchMessages theo thứ tự tăng dần',
        () async {
      var tick = DateTime.utc(2026, 12, 23, 8, 0);
      final repo = DriftAiChatRepository(
        db,
        currentUserIdGetter: () => null,
        nowUtcGetter: () {
          final current = tick;
          tick = tick.add(const Duration(seconds: 5));
          return current;
        },
      );

      final userRes = await repo.appendMessage(
        role: AiChatRole.user,
        content: '  Tháng này chi bao nhiêu?  ',
      );
      final botRes = await repo.appendMessage(
        role: AiChatRole.assistant,
        content: 'Bạn đã chi 2.500.000 ₫.',
      );

      expect(userRes.isSuccess, isTrue);
      expect(botRes.isSuccess, isTrue);
      expect(userRes.dataOrNull!.userId, isNull);
      expect(userRes.dataOrNull!.content, 'Tháng này chi bao nhiêu?');

      final list = await repo.watchMessages().first;
      expect(list.length, 2);
      expect(list[0].role, AiChatRole.user);
      expect(list[1].role, AiChatRole.assistant);

      final rawRows = await db.select(db.aiChatMessages).get();
      expect(rawRows.length, 2);
      expect(rawRows.every((r) => r.syncStatus == SyncStatus.pending), isTrue);
    });

    test('lưu tin nhắn Authenticated với userId và từ chối nội dung rỗng',
        () async {
      final repo = DriftAiChatRepository(
        db,
        currentUserIdGetter: () => 'user-123',
      );

      final emptyRes = await repo.appendMessage(
        role: AiChatRole.user,
        content: '   ',
      );
      expect(emptyRes.isFailure, isTrue);
      expect(emptyRes.errorOrNull?.type, AppErrorType.validation);

      final okRes = await repo.appendMessage(
        role: AiChatRole.user,
        content: 'Gợi ý tiết kiệm',
      );
      expect(okRes.isSuccess, isTrue);
      expect(okRes.dataOrNull!.userId, 'user-123');
    });

    test('clearHistory xóa mềm tất cả tin nhắn và giữ syncStatus = pending',
        () async {
      final repo = DriftAiChatRepository(
        db,
        currentUserIdGetter: () => 'user-123',
      );

      await repo.appendMessage(role: AiChatRole.user, content: 'Câu 1');
      await repo.appendMessage(role: AiChatRole.assistant, content: 'Đáp 1');

      final cleared = await repo.clearHistory();
      expect(cleared.isSuccess, isTrue);
      expect(cleared.dataOrNull, 2);

      final active = await repo.watchMessages().first;
      expect(active, isEmpty);

      // Bảng vật lý vẫn giữ bản ghi soft delete + syncStatus = pending để đồng bộ
      final rawRows = await db.select(db.aiChatMessages).get();
      expect(rawRows.length, 2);
      expect(rawRows.every((r) => r.deletedAt != null), isTrue);
      expect(rawRows.every((r) => r.syncStatus == SyncStatus.pending), isTrue);

      // Thêm tin nhắn mới sau khi xóa vẫn hoạt động bình thường
      await repo.appendMessage(role: AiChatRole.user, content: 'Câu mới');
      final activeAfter = await repo.watchMessages().first;
      expect(activeAfter.length, 1);
      expect(activeAfter.single.content, 'Câu mới');
    });
  });
}

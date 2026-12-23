import '../../../core/ai/gemini_client.dart';
import '../../../core/ai/gemini_models.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/result.dart';
import '../../../core/platform/network_status_service.dart';
import '../domain/ai_assistant_repository.dart';
import '../domain/ai_chat_message_model.dart';
import '../domain/financial_context_snapshot.dart';
import '../domain/local_financial_advisor.dart';

/// Service chatbot tài chính dùng Gemini text generation + fallback cục bộ trên dữ liệu thật.
class GeminiChatService implements AiChatResponderService {
  GeminiChatService({
    required this._geminiClient,
    required this._networkStatus,
    this._advisor = const LocalFinancialAdvisor(),
  });

  /// Giới hạn số tin nhắn lịch sử gửi kèm cho Gemini để tiết kiệm token.
  static const int maxHistoryMessages = 10;

  static const String _offlineNotice =
      'Đang ngoại tuyến — trợ lý trả lời trực tiếp từ dữ liệu chi tiêu trên thiết bị.';
  static const String _noKeyNotice =
      'Chưa cấu hình Gemini AI — trợ lý trả lời từ dữ liệu chi tiêu trên thiết bị.';
  static const String _aiErrorNotice =
      'Kết nối Gemini AI tạm gián đoạn — trợ lý đã phản hồi từ dữ liệu cục bộ.';

  final GeminiClient _geminiClient;
  final NetworkStatusService _networkStatus;
  final LocalFinancialAdvisor _advisor;

  @override
  Future<Result<AiChatReply>> reply({
    required String question,
    required FinancialContextSnapshot snapshot,
    required List<AiChatMessageModel> recentMessages,
  }) async {
    final trimmedQuestion = question.trim();
    if (trimmedQuestion.isEmpty) {
      return const Result.failure(
        AppException(
          message: 'Vui lòng nhập câu hỏi cho trợ lý AI.',
          type: AppErrorType.validation,
        ),
      );
    }

    if (!_geminiClient.isConfigured) {
      return Result.success(
        AiChatReply(
          text: _advisor.replyToQuestion(trimmedQuestion, snapshot),
          isFallback: true,
          noticeMessage: _noKeyNotice,
        ),
      );
    }

    final online = await _networkStatus.isOnline();
    if (!online) {
      return Result.success(
        AiChatReply(
          text: _advisor.replyToQuestion(trimmedQuestion, snapshot),
          isFallback: true,
          noticeMessage: _offlineNotice,
        ),
      );
    }

    final systemInstruction = GeminiContent(
      role: 'system',
      parts: [
        GeminiTextPart(_buildSystemInstruction(snapshot)),
      ],
    );

    final contents = _buildConversationContents(
      recentMessages: recentMessages,
      currentQuestion: trimmedQuestion,
    );

    final aiResult = await _geminiClient.generateText(
      systemInstruction: systemInstruction,
      contents: contents,
      temperature: 0.4,
      maxOutputTokens: 1024,
    );

    if (aiResult is Failure<GeminiGenerateResponse>) {
      return Result.success(
        AiChatReply(
          text: _advisor.replyToQuestion(trimmedQuestion, snapshot),
          isFallback: true,
          noticeMessage: _safeNotice(aiResult.error),
        ),
      );
    }

    final replyText = aiResult.dataOrNull?.text.trim() ?? '';
    if (replyText.isEmpty) {
      return Result.success(
        AiChatReply(
          text: _advisor.replyToQuestion(trimmedQuestion, snapshot),
          isFallback: true,
          noticeMessage: _aiErrorNotice,
        ),
      );
    }

    return Result.success(
      AiChatReply(
        text: replyText,
        isFallback: false,
      ),
    );
  }

  List<GeminiContent> _buildConversationContents({
    required List<AiChatMessageModel> recentMessages,
    required String currentQuestion,
  }) {
    final validHistory = recentMessages
        .where((m) => !m.isDeleted && m.content.trim().isNotEmpty)
        .toList();

    // Tránh gửi lặp câu hỏi hiện tại nếu caller đã append vào lịch sử trước khi gọi AI.
    if (validHistory.isNotEmpty &&
        validHistory.last.isUser &&
        validHistory.last.content.trim() == currentQuestion) {
      validHistory.removeLast();
    }

    final window = validHistory.length > maxHistoryMessages
        ? validHistory.sublist(validHistory.length - maxHistoryMessages)
        : validHistory;

    return [
      for (final msg in window)
        GeminiContent(
          role: msg.isUser ? 'user' : 'model',
          parts: [GeminiTextPart(msg.content.trim())],
        ),
      GeminiContent(
        role: 'user',
        parts: [GeminiTextPart(currentQuestion)],
      ),
    ];
  }

  String _safeNotice(AppException error) {
    if (error.type == AppErrorType.network) {
      return _offlineNotice;
    }
    if (error.type == AppErrorType.unauthorized) {
      return _noKeyNotice;
    }
    return _aiErrorNotice;
  }

  String _buildSystemInstruction(FinancialContextSnapshot snapshot) {
    return '''
Bạn là Trợ lý Tài chính Cá nhân SpendWise, trả lời bằng tiếng Việt tự nhiên, ngắn gọn, chính xác và thân thiện.
Quy tắc bắt buộc:
1. Chỉ dựa vào số liệu thực tế trong NGỮ CẢNH TÀI CHÍNH CÁ NHÂN dưới đây; không tự bịa con số.
2. Định dạng tiền tệ rõ ràng kiểu Việt Nam (ví dụ: 1.250.000 ₫).
3. Nếu dữ liệu tháng còn ít, nêu rõ thay vì suy đoán.

${snapshot.toPromptText()}
'''.trim();
  }
}

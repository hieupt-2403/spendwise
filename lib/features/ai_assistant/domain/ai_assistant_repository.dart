import 'package:equatable/equatable.dart';

import '../../../core/errors/result.dart';
import '../../categories/domain/category_model.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../wallets/domain/wallet_model.dart';
import 'ai_chat_message_model.dart';
import 'financial_context_snapshot.dart';
import 'nlp_transaction_draft.dart';
import 'spending_insight_report.dart';

/// Phản hồi từ trợ lý Chatbot AI hoặc fallback cục bộ.
class AiChatReply extends Equatable {
  const AiChatReply({
    required this.text,
    required this.isFallback,
    this.noticeMessage,
  });

  final String text;
  final bool isFallback;
  final String? noticeMessage;

  @override
  List<Object?> get props => [text, isFallback, noticeMessage];
}

/// Repository lưu trữ và đồng bộ lịch sử hội thoại AI (`ai_chat_messages`).
abstract interface class AiChatRepository {
  Stream<List<AiChatMessageModel>> watchMessages();

  Future<Result<AiChatMessageModel>> appendMessage({
    required AiChatRole role,
    required String content,
  });

  Future<Result<int>> clearHistory();
}

/// Service tách câu mô tả giao dịch tiếng Việt thành danh sách bản nháp.
abstract interface class AiNlpParserService {
  Future<Result<NlpParseResult>> parseTransactions({
    required String rawText,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    String? defaultWalletId,
    String? defaultSecondaryWalletId,
    TransactionSource source = TransactionSource.nlp,
    DateTime? referenceNow,
  });
}

/// Service trả lời câu hỏi tài chính cá nhân dựa trên [FinancialContextSnapshot].
abstract interface class AiChatResponderService {
  Future<Result<AiChatReply>> reply({
    required String question,
    required FinancialContextSnapshot snapshot,
    required List<AiChatMessageModel> recentMessages,
  });
}

/// Service sinh báo cáo phân tích thói quen chi tiêu từ [FinancialContextSnapshot].
abstract interface class AiInsightService {
  Future<Result<SpendingInsightReport>> generateInsights({
    required FinancialContextSnapshot snapshot,
  });
}

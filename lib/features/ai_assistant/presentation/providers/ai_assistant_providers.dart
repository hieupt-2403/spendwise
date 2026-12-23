import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ai/gemini_client.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/platform/voice_input_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../budgets/presentation/providers/budget_providers.dart';
import '../../../categories/domain/category_model.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../goals/presentation/providers/goal_providers.dart';
import '../../../sync/presentation/providers/sync_providers.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../data/drift_ai_chat_repository.dart';
import '../../data/gemini_chat_service.dart';
import '../../data/gemini_insight_service.dart';
import '../../data/gemini_nlp_parser_service.dart';
import '../../domain/ai_assistant_repository.dart';
import '../../domain/ai_chat_message_model.dart';
import '../../domain/financial_context_snapshot.dart';
import '../../domain/nlp_transaction_draft.dart';
import '../../domain/spending_insight_report.dart';

/// 4 câu hỏi gợi ý nhanh cho Chatbot AI trên dữ liệu thật.
const List<String> kAiChatQuickSuggestions = [
  'Tổng thu chi tháng này của tôi thế nào?',
  'Tháng này tôi chi nhiều nhất vào đâu?',
  'Ngân sách nào đang sắp vượt hạn mức?',
  'Gợi ý cách tiết kiệm hiệu quả hơn?',
];

/// Provider repository lưu lịch sử chat AI (`ai_chat_messages`).
final aiChatRepositoryProvider = Provider<AiChatRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftAiChatRepository(
    db,
    currentUserIdGetter: () => ref.read(currentUserIdProvider),
  );
});

/// Provider tách giao dịch tiếng Việt đa khoản qua Gemini + fallback cục bộ.
final aiNlpParserServiceProvider = Provider<AiNlpParserService>((ref) {
  return GeminiNlpParserService(
    geminiClient: ref.watch(geminiClientProvider),
    networkStatus: ref.watch(networkStatusServiceProvider),
  );
});

/// Provider Chatbot AI trả lời trên ngữ cảnh tài chính thật + fallback cục bộ.
final aiChatResponderServiceProvider = Provider<AiChatResponderService>((ref) {
  return GeminiChatService(
    geminiClient: ref.watch(geminiClientProvider),
    networkStatus: ref.watch(networkStatusServiceProvider),
  );
});

/// Provider phân tích thói quen chi tiêu + fallback cục bộ.
final aiInsightServiceProvider = Provider<AiInsightService>((ref) {
  return GeminiInsightService(
    geminiClient: ref.watch(geminiClientProvider),
    networkStatus: ref.watch(networkStatusServiceProvider),
  );
});

/// Stream lịch sử hội thoại AI từ bảng `ai_chat_messages`.
final aiChatMessagesProvider = StreamProvider<List<AiChatMessageModel>>((ref) {
  return ref.watch(aiChatRepositoryProvider).watchMessages();
});

/// Ngữ cảnh tài chính ẩn danh tổng hợp từ dữ liệu thật trên thiết bị.
final financialContextSnapshotProvider =
    Provider<AsyncValue<FinancialContextSnapshot>>((ref) {
  final walletsAsync = ref.watch(walletsProvider);
  final totalAssetsAsync = ref.watch(totalAssetsProvider);
  final currentRange = ref.watch(currentMonthDateRangeProvider);
  final prevRange = DateRangeQuery(
    start: DateTime(currentRange.start.year, currentRange.start.month - 1, 1),
    end: DateTime(
      currentRange.start.year,
      currentRange.start.month,
      0,
      23,
      59,
      59,
      999,
    ),
  );
  final currentSummaryAsync = ref.watch(currentMonthSummaryProvider);
  final prevSummaryAsync = ref.watch(periodSummaryProvider(prevRange));
  final expenseTotalsAsync = ref.watch(
    categoryExpenseTotalsProvider(currentRange),
  );
  final topExpensesAsync = ref.watch(
    topExpensesProvider(
      TopExpensesQuery(
        start: currentRange.start,
        end: currentRange.end,
        limit: 5,
      ),
    ),
  );
  final categoriesMapAsync = ref.watch(allCategoriesMapProvider);
  final budgetsAsync = ref.watch(budgetsWithProgressProvider);
  final goalsAsync = ref.watch(goalsProvider);

  if (walletsAsync.hasError) {
    return AsyncError(walletsAsync.error!, walletsAsync.stackTrace!);
  }
  if (currentSummaryAsync.hasError) {
    return AsyncError(
      currentSummaryAsync.error!,
      currentSummaryAsync.stackTrace!,
    );
  }
  if (!walletsAsync.hasValue || !currentSummaryAsync.hasValue) {
    return const AsyncLoading();
  }

  final wallets = walletsAsync.value!;
  final currentSummary = currentSummaryAsync.value!;
  final categoriesMap = categoriesMapAsync.value ?? const <String, CategoryModel>{};
  final totalAssets = totalAssetsAsync.value ??
      wallets.fold<int>(0, (sum, item) => sum + item.currentBalance);
  final totalExpense = currentSummary.totalExpense;

  final topCategories = (expenseTotalsAsync.value ?? const [])
      .take(6)
      .map((item) {
        final pct =
            totalExpense <= 0 ? 0.0 : (item.totalAmount / totalExpense) * 100;
        return CategorySpendBrief(
          categoryName: categoriesMap[item.categoryId]?.name ?? 'Khác',
          totalAmount: item.totalAmount,
          transactionCount: item.transactionCount,
          percentage: pct,
        );
      })
      .toList();

  final topExpenses = (topExpensesAsync.value ?? const [])
      .take(5)
      .map((tx) {
        final categoryName = tx.categoryId == null
            ? 'Khác'
            : (categoriesMap[tx.categoryId]?.name ?? 'Khác');
        return ExpenseHighlightBrief(
          categoryName: categoryName,
          amount: tx.amount,
          occurredAt: tx.occurredAt.toLocal(),
          note: tx.note,
        );
      })
      .toList();

  final budgets = (budgetsAsync.value ?? const [])
      .map(
        (b) => BudgetStatusBrief(
          categoryName: categoriesMap[b.budget.categoryId]?.name ?? 'Khác',
          limitAmount: b.budget.amountLimit,
          spentAmount: b.spentAmount,
          progressRatio: b.progress,
        ),
      )
      .toList();

  final goals = (goalsAsync.value ?? const [])
      .map(
        (g) => GoalStatusBrief(
          name: g.name,
          targetAmount: g.targetAmount,
          currentAmount: g.currentAmount,
          targetDate: g.targetDate,
          isCompleted: g.isCompleted,
        ),
      )
      .toList();

  return AsyncData(
    FinancialContextSnapshot(
      generatedAt: DateTime.now(),
      totalAssets: totalAssets,
      monthIncome: currentSummary.totalIncome,
      monthExpense: totalExpense,
      previousMonthExpense: prevSummaryAsync.value?.totalExpense ?? 0,
      wallets: [
        for (final item in wallets)
          WalletBalanceBrief(
            name: item.wallet.name,
            typeLabel: item.wallet.type.label,
            currentBalance: item.currentBalance,
          ),
      ],
      topExpenseCategories: topCategories,
      topExpenses: topExpenses,
      budgets: budgets,
      goals: goals,
    ),
  );
});

/// Kết quả lưu hàng loạt các bản nháp NLP đã chọn.
class NlpBatchSaveResult extends Equatable {
  const NlpBatchSaveResult({
    required this.savedCount,
    required this.failedCount,
    this.errorMessage,
  });

  final int savedCount;
  final int failedCount;
  final String? errorMessage;

  bool get hasErrors => failedCount > 0 || errorMessage != null;

  @override
  List<Object?> get props => [savedCount, failedCount, errorMessage];
}

/// Trạng thái tab Nhập nhanh NLP.
class NlpQuickEntryState extends Equatable {
  const NlpQuickEntryState({
    this.inputText = '',
    this.inputSource = TransactionSource.nlp,
    this.drafts = const [],
    this.parseSource,
    this.noticeMessage,
    this.errorMessage,
    this.isParsing = false,
    this.isSaving = false,
    this.isListeningVoice = false,
  });

  final String inputText;
  final TransactionSource inputSource;
  final List<NlpTransactionDraft> drafts;
  final NlpParseSource? parseSource;
  final String? noticeMessage;
  final String? errorMessage;
  final bool isParsing;
  final bool isSaving;
  final bool isListeningVoice;

  int get selectedCount => drafts.where((d) => d.isSelected).length;

  int get validSelectedCount =>
      drafts.where((d) => d.isSelected && d.isValid).length;

  int get invalidSelectedCount =>
      drafts.where((d) => d.isSelected && !d.isValid).length;

  bool get canSaveSelected =>
      !isSaving && validSelectedCount > 0 && invalidSelectedCount == 0;

  NlpQuickEntryState copyWith({
    String? inputText,
    TransactionSource? inputSource,
    List<NlpTransactionDraft>? drafts,
    NlpParseSource? parseSource,
    String? noticeMessage,
    String? errorMessage,
    bool? isParsing,
    bool? isSaving,
    bool? isListeningVoice,
    bool clearParseSource = false,
    bool clearNoticeMessage = false,
    bool clearErrorMessage = false,
  }) {
    return NlpQuickEntryState(
      inputText: inputText ?? this.inputText,
      inputSource: inputSource ?? this.inputSource,
      drafts: drafts ?? this.drafts,
      parseSource: clearParseSource ? null : (parseSource ?? this.parseSource),
      noticeMessage: clearNoticeMessage
          ? null
          : (noticeMessage ?? this.noticeMessage),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      isParsing: isParsing ?? this.isParsing,
      isSaving: isSaving ?? this.isSaving,
      isListeningVoice: isListeningVoice ?? this.isListeningVoice,
    );
  }

  @override
  List<Object?> get props => [
        inputText,
        inputSource,
        drafts,
        parseSource,
        noticeMessage,
        errorMessage,
        isParsing,
        isSaving,
        isListeningVoice,
      ];
}

/// Controller điều phối tách giao dịch NLP, giọng nói và lưu hàng loạt vào Drift.
class NlpQuickEntryController extends Notifier<NlpQuickEntryState> {
  @override
  NlpQuickEntryState build() => const NlpQuickEntryState();

  void setInputText(
    String text, {
    TransactionSource source = TransactionSource.nlp,
  }) {
    state = state.copyWith(
      inputText: text,
      inputSource: source,
      clearErrorMessage: true,
    );
  }

  Future<VoiceListenOutcome> listenVoice() async {
    if (state.isListeningVoice) {
      return const VoiceListenOutcome.cancelled();
    }

    state = state.copyWith(
      isListeningVoice: true,
      clearErrorMessage: true,
    );

    final outcome = await ref.read(voiceInputServiceProvider).listenOnce();
    if (!ref.mounted) return outcome;

    if (outcome.isRecognized) {
      final spoken = outcome.transcript!.trim();
      final current = state.inputText.trim();
      final combined = current.isEmpty ? spoken : '$current, $spoken';
      state = state.copyWith(
        isListeningVoice: false,
        inputText: combined,
        inputSource: TransactionSource.voice,
      );
    } else {
      state = state.copyWith(isListeningVoice: false);
    }

    return outcome;
  }

  Future<Result<NlpParseResult>> parseInput(
    String rawText, {
    TransactionSource? source,
  }) async {
    final effectiveSource = source ?? state.inputSource;
    state = state.copyWith(
      inputText: rawText,
      isParsing: true,
      clearNoticeMessage: true,
      clearErrorMessage: true,
    );

    final walletItems = ref.read(walletsProvider).value ??
        await ref.read(walletsProvider.future).catchError(
              (_) => const <WalletWithBalance>[],
            );
    if (!ref.mounted) {
      return const Result.failure(
        AppException(message: 'Thao tác đã bị hủy.', type: AppErrorType.unknown),
      );
    }

    final categories = ref.read(categoriesProvider).value ??
        await ref.read(categoriesProvider.future).catchError(
              (_) => const <CategoryModel>[],
            );
    if (!ref.mounted) {
      return const Result.failure(
        AppException(message: 'Thao tác đã bị hủy.', type: AppErrorType.unknown),
      );
    }

    String? defaultWalletId;
    String? defaultSecondaryWalletId;
    try {
      final txRepo = ref.read(transactionRepositoryProvider);
      final lastExpense = await txRepo.getLastUsedSelection(
        TransactionType.expense,
      );
      defaultWalletId = lastExpense?.walletId;
      final lastTransfer = await txRepo.getLastUsedSelection(
        TransactionType.transfer,
      );
      defaultSecondaryWalletId = lastTransfer?.secondaryId;
    } catch (_) {
      // Bỏ qua khi test không override chi tiết getLastUsedSelection.
    }

    if (!ref.mounted) {
      return const Result.failure(
        AppException(message: 'Thao tác đã bị hủy.', type: AppErrorType.unknown),
      );
    }

    final activeWallets = walletItems.map((item) => item.wallet).toList();
    final result = await ref.read(aiNlpParserServiceProvider).parseTransactions(
          rawText: rawText,
          wallets: activeWallets,
          categories: categories,
          defaultWalletId: defaultWalletId,
          defaultSecondaryWalletId: defaultSecondaryWalletId,
          source: effectiveSource,
        );

    if (!ref.mounted) return result;

    result.when(
      success: (data) {
        state = state.copyWith(
          isParsing: false,
          drafts: data.drafts,
          parseSource: data.parseSource,
          noticeMessage: data.noticeMessage,
          clearNoticeMessage: data.noticeMessage == null,
          clearErrorMessage: true,
        );
      },
      failure: (error) {
        state = state.copyWith(
          isParsing: false,
          errorMessage: error.message,
        );
      },
    );

    return result;
  }

  void toggleDraftSelection(String localId) {
    final updated = [
      for (final draft in state.drafts)
        if (draft.localId == localId)
          draft.copyWith(isSelected: !draft.isSelected)
        else
          draft,
    ];
    state = state.copyWith(drafts: updated, clearErrorMessage: true);
  }

  void selectAllDrafts(bool selected) {
    final updated = [
      for (final draft in state.drafts) draft.copyWith(isSelected: selected),
    ];
    state = state.copyWith(drafts: updated, clearErrorMessage: true);
  }

  void updateDraft(NlpTransactionDraft updatedDraft) {
    final updated = [
      for (final draft in state.drafts)
        if (draft.localId == updatedDraft.localId) updatedDraft else draft,
    ];
    state = state.copyWith(drafts: updated, clearErrorMessage: true);
  }

  void removeDraft(String localId) {
    final updated =
        state.drafts.where((draft) => draft.localId != localId).toList();
    state = state.copyWith(
      drafts: updated,
      clearErrorMessage: true,
      clearParseSource: updated.isEmpty,
      clearNoticeMessage: updated.isEmpty,
    );
  }

  void clearDrafts() {
    state = state.copyWith(
      drafts: const [],
      clearParseSource: true,
      clearNoticeMessage: true,
      clearErrorMessage: true,
    );
  }

  Future<NlpBatchSaveResult> saveSelectedDrafts() async {
    if (state.isSaving) {
      return const NlpBatchSaveResult(savedCount: 0, failedCount: 0);
    }

    final selected = state.drafts.where((d) => d.isSelected).toList();
    if (selected.isEmpty) {
      const msg = 'Vui lòng chọn ít nhất một giao dịch để lưu.';
      state = state.copyWith(errorMessage: msg);
      return const NlpBatchSaveResult(
        savedCount: 0,
        failedCount: 0,
        errorMessage: msg,
      );
    }

    for (final draft in selected) {
      final warning = draft.validationWarning;
      if (warning != null) {
        state = state.copyWith(errorMessage: warning);
        return NlpBatchSaveResult(
          savedCount: 0,
          failedCount: 1,
          errorMessage: warning,
        );
      }
    }

    state = state.copyWith(isSaving: true, clearErrorMessage: true);

    final txRepo = ref.read(transactionRepositoryProvider);
    final savedIds = <String>{};
    var failedCount = 0;
    String? firstError;

    for (final draft in selected) {
      final result = await txRepo.createTransaction(
        type: draft.type,
        amount: draft.amount,
        walletId: draft.walletId!,
        toWalletId: draft.type == TransactionType.transfer
            ? draft.toWalletId
            : null,
        categoryId: draft.type == TransactionType.transfer
            ? null
            : draft.categoryId,
        occurredAt: draft.occurredAt,
        note: draft.note,
        source: draft.source,
      );

      result.when(
        success: (_) => savedIds.add(draft.localId),
        failure: (error) {
          failedCount++;
          firstError ??= error.message;
        },
      );
    }

    if (!ref.mounted) {
      return NlpBatchSaveResult(
        savedCount: savedIds.length,
        failedCount: failedCount,
        errorMessage: firstError,
      );
    }

    final remaining = state.drafts
        .where((draft) => !savedIds.contains(draft.localId))
        .toList();

    if (remaining.isEmpty && failedCount == 0) {
      state = const NlpQuickEntryState();
    } else {
      state = state.copyWith(
        isSaving: false,
        drafts: remaining,
        errorMessage: firstError,
        clearErrorMessage: firstError == null,
      );
    }

    return NlpBatchSaveResult(
      savedCount: savedIds.length,
      failedCount: failedCount,
      errorMessage: firstError,
    );
  }
}

final nlpQuickEntryControllerProvider =
    NotifierProvider<NlpQuickEntryController, NlpQuickEntryState>(
  NlpQuickEntryController.new,
);

/// Trạng thái UI của tab Chatbot AI.
class AiChatUiState extends Equatable {
  const AiChatUiState({
    this.isSending = false,
    this.isClearing = false,
    this.isFallbackMode = false,
    this.noticeMessage,
    this.errorMessage,
  });

  final bool isSending;
  final bool isClearing;
  final bool isFallbackMode;
  final String? noticeMessage;
  final String? errorMessage;

  AiChatUiState copyWith({
    bool? isSending,
    bool? isClearing,
    bool? isFallbackMode,
    String? noticeMessage,
    String? errorMessage,
    bool clearNoticeMessage = false,
    bool clearErrorMessage = false,
  }) {
    return AiChatUiState(
      isSending: isSending ?? this.isSending,
      isClearing: isClearing ?? this.isClearing,
      isFallbackMode: isFallbackMode ?? this.isFallbackMode,
      noticeMessage: clearNoticeMessage
          ? null
          : (noticeMessage ?? this.noticeMessage),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        isSending,
        isClearing,
        isFallbackMode,
        noticeMessage,
        errorMessage,
      ];
}

/// Controller điều phối gửi câu hỏi, lưu Drift và xóa lịch sử Chatbot AI.
class AiChatController extends Notifier<AiChatUiState> {
  @override
  AiChatUiState build() => const AiChatUiState();

  Future<Result<AiChatReply>> sendMessage(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty) {
      const error = AppException(
        message: 'Vui lòng nhập câu hỏi cho trợ lý AI.',
        type: AppErrorType.validation,
      );
      state = state.copyWith(errorMessage: error.message);
      return const Result.failure(error);
    }

    if (state.isSending) {
      return const Result.failure(
        AppException(
          message: 'Trợ lý đang xử lý câu hỏi trước đó.',
          type: AppErrorType.validation,
        ),
      );
    }

    final recentMessages = List<AiChatMessageModel>.from(
      ref.read(aiChatMessagesProvider).value ?? const <AiChatMessageModel>[],
    );

    state = state.copyWith(
      isSending: true,
      clearErrorMessage: true,
    );

    final repo = ref.read(aiChatRepositoryProvider);
    final appendUserResult = await repo.appendMessage(
      role: AiChatRole.user,
      content: trimmed,
    );

    if (!ref.mounted) {
      return const Result.failure(
        AppException(message: 'Thao tác đã bị hủy.', type: AppErrorType.unknown),
      );
    }

    if (appendUserResult is Failure<AiChatMessageModel>) {
      state = state.copyWith(
        isSending: false,
        errorMessage: appendUserResult.error.message,
      );
      return Result.failure(appendUserResult.error);
    }

    final snapshot = ref.read(financialContextSnapshotProvider).value ??
        FinancialContextSnapshot(
          generatedAt: DateTime.now(),
          totalAssets: 0,
          monthIncome: 0,
          monthExpense: 0,
          previousMonthExpense: 0,
        );

    final replyResult = await ref.read(aiChatResponderServiceProvider).reply(
          question: trimmed,
          snapshot: snapshot,
          recentMessages: recentMessages,
        );

    if (!ref.mounted) return replyResult;

    if (replyResult is Success<AiChatReply>) {
      final reply = replyResult.data;
      final appendBotResult = await repo.appendMessage(
        role: AiChatRole.assistant,
        content: reply.text,
      );
      if (!ref.mounted) return replyResult;

      state = state.copyWith(
        isSending: false,
        isFallbackMode: reply.isFallback,
        noticeMessage: reply.noticeMessage,
        clearNoticeMessage: reply.noticeMessage == null,
        errorMessage: appendBotResult is Failure<AiChatMessageModel>
            ? appendBotResult.error.message
            : null,
        clearErrorMessage: appendBotResult is Success<AiChatMessageModel>,
      );
      return replyResult;
    }

    final failure = replyResult as Failure<AiChatReply>;
    state = state.copyWith(
      isSending: false,
      errorMessage: failure.error.message,
    );
    return replyResult;
  }

  Future<Result<int>> clearHistory() async {
    if (state.isClearing) {
      return const Result.success(0);
    }

    state = state.copyWith(isClearing: true, clearErrorMessage: true);
    final result = await ref.read(aiChatRepositoryProvider).clearHistory();
    if (!ref.mounted) return result;

    result.when(
      success: (_) {
        state = const AiChatUiState();
      },
      failure: (error) {
        state = state.copyWith(
          isClearing: false,
          errorMessage: error.message,
        );
      },
    );
    return result;
  }
}

final aiChatControllerProvider =
    NotifierProvider<AiChatController, AiChatUiState>(AiChatController.new);

/// Trạng thái tab Phân tích chi tiêu AI (cache kết quả theo phiên).
class AiInsightState extends Equatable {
  const AiInsightState({
    this.report,
    this.isLoading = false,
    this.errorMessage,
  });

  final SpendingInsightReport? report;
  final bool isLoading;
  final String? errorMessage;

  AiInsightState copyWith({
    SpendingInsightReport? report,
    bool? isLoading,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AiInsightState(
      report: report ?? this.report,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [report, isLoading, errorMessage];
}

/// Controller tải và cache báo cáo phân tích thói quen chi tiêu.
class AiInsightController extends Notifier<AiInsightState> {
  @override
  AiInsightState build() => const AiInsightState();

  Future<Result<SpendingInsightReport>> loadInsights({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && state.report != null) {
      return Result.success(state.report!);
    }
    if (state.isLoading && !forceRefresh) {
      return Result.failure(
        const AppException(
          message: 'Đang tổng hợp báo cáo phân tích.',
          type: AppErrorType.validation,
        ),
      );
    }

    state = state.copyWith(isLoading: true, clearErrorMessage: true);

    final snapshot = ref.read(financialContextSnapshotProvider).value ??
        FinancialContextSnapshot(
          generatedAt: DateTime.now(),
          totalAssets: 0,
          monthIncome: 0,
          monthExpense: 0,
          previousMonthExpense: 0,
        );

    final result = await ref
        .read(aiInsightServiceProvider)
        .generateInsights(snapshot: snapshot);

    if (!ref.mounted) return result;

    result.when(
      success: (report) {
        state = state.copyWith(
          isLoading: false,
          report: report,
          clearErrorMessage: true,
        );
      },
      failure: (error) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: error.message,
        );
      },
    );

    return result;
  }
}

final aiInsightControllerProvider =
    NotifierProvider<AiInsightController, AiInsightState>(
  AiInsightController.new,
);

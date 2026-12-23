import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/ai/gemini_client.dart';
import 'package:spendwise/core/ai/gemini_models.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/platform/network_status_service.dart';
import 'package:spendwise/core/platform/voice_input_service.dart';
import 'package:spendwise/core/router/routes.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/ai_assistant/data/gemini_chat_service.dart';
import 'package:spendwise/features/ai_assistant/data/gemini_insight_service.dart';
import 'package:spendwise/features/ai_assistant/data/gemini_nlp_parser_service.dart';
import 'package:spendwise/features/ai_assistant/domain/ai_assistant_repository.dart';
import 'package:spendwise/features/ai_assistant/domain/ai_chat_message_model.dart';
import 'package:spendwise/features/ai_assistant/presentation/providers/ai_assistant_providers.dart';
import 'package:spendwise/features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import 'package:spendwise/features/ai_assistant/presentation/widgets/nlp_draft_edit_sheet.dart';
import 'package:spendwise/features/budgets/domain/budget_model.dart';
import 'package:spendwise/features/budgets/presentation/providers/budget_providers.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:spendwise/features/goals/domain/goal_model.dart';
import 'package:spendwise/features/goals/presentation/providers/goal_providers.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';
import 'package:spendwise/features/wallets/presentation/providers/wallet_providers.dart';
import 'package:spendwise/shared/widgets/widgets.dart';

class _FakeUnconfiguredGeminiClient implements GeminiClient {
  @override
  bool get isConfigured => false;

  @override
  Future<Result<GeminiGenerateResponse>> generateContent(
    GeminiGenerateRequest request, {
    Duration? timeout,
  }) async {
    return const Result.failure(
      AppException(
        message: 'Chưa cấu hình khóa Gemini AI.',
        type: AppErrorType.unauthorized,
      ),
    );
  }

  @override
  Future<Result<GeminiGenerateResponse>> generateJson({
    required List<GeminiContent> contents,
    GeminiContent? systemInstruction,
    Map<String, dynamic>? responseSchema,
    String? model,
    double temperature = 0.1,
    int maxOutputTokens = 2048,
    Duration? timeout,
  }) => generateContent(GeminiGenerateRequest(contents: contents));

  @override
  Future<Result<GeminiGenerateResponse>> generateText({
    required List<GeminiContent> contents,
    GeminiContent? systemInstruction,
    String? model,
    double temperature = 0.4,
    int maxOutputTokens = 2048,
    Duration? timeout,
  }) => generateContent(GeminiGenerateRequest(contents: contents));
}

class _FakeNetworkStatusService implements NetworkStatusService {
  const _FakeNetworkStatusService(this.online);

  final bool online;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> watchIsOnline() => Stream.value(online);
}

class _InMemoryAiChatRepository implements AiChatRepository {
  _InMemoryAiChatRepository([List<AiChatMessageModel>? seed])
    : _items = List<AiChatMessageModel>.from(seed ?? const []);

  final List<AiChatMessageModel> _items;
  final _controller = StreamController<List<AiChatMessageModel>>.broadcast();
  int _counter = 0;

  @override
  Stream<List<AiChatMessageModel>> watchMessages() async* {
    yield List<AiChatMessageModel>.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<Result<AiChatMessageModel>> appendMessage({
    required AiChatRole role,
    required String content,
  }) async {
    _counter++;
    final now = DateTime.now().toUtc();
    final msg = AiChatMessageModel(
      id: 'msg-$_counter',
      userId: null,
      role: role,
      content: content,
      createdAt: now,
      updatedAt: now,
    );
    _items.add(msg);
    _controller.add(List<AiChatMessageModel>.unmodifiable(_items));
    return Result.success(msg);
  }

  @override
  Future<Result<int>> clearHistory() async {
    final count = _items.length;
    _items.clear();
    _controller.add(const []);
    return Result.success(count);
  }

  void dispose() {
    _controller.close();
  }
}

class _CreatedTxRecord {
  const _CreatedTxRecord({
    required this.type,
    required this.amount,
    required this.walletId,
    this.toWalletId,
    this.categoryId,
    this.note,
    required this.source,
  });

  final TransactionType type;
  final int amount;
  final String walletId;
  final String? toWalletId;
  final String? categoryId;
  final String? note;
  final TransactionSource source;
}

class _RecordingTransactionRepository implements TransactionRepository {
  final List<_CreatedTxRecord> createdCalls = [];
  int _counter = 0;

  @override
  Future<Result<TransactionModel>> createTransaction({
    required TransactionType type,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
    TransactionSource source = TransactionSource.manual,
    String? recurringRuleId,
  }) async {
    _counter++;
    createdCalls.add(
      _CreatedTxRecord(
        type: type,
        amount: amount,
        walletId: walletId,
        toWalletId: toWalletId,
        categoryId: categoryId,
        note: note,
        source: source,
      ),
    );
    final now = DateTime.now();
    return Result.success(
      TransactionModel(
        id: 'tx-$_counter',
        type: type,
        amount: amount,
        walletId: walletId,
        toWalletId: toWalletId,
        categoryId: categoryId,
        note: note,
        occurredAt: occurredAt,
        source: source,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<LastUsedSelection?> getLastUsedSelection(TransactionType type) async {
    return null;
  }

  @override
  Future<Result<TransactionPageResult>> getTransactionsPage({
    required TransactionFilter filter,
    int page = 0,
    int pageSize = TransactionConstraints.defaultPageSize,
    Map<String, String> categoryNamesById = const {},
  }) async =>
      const Result.success(
        TransactionPageResult(
          items: [],
          summary: TransactionSummary.zero,
          totalCount: 0,
          hasMore: false,
        ),
      );

  @override
  Stream<List<TransactionModel>> watchTransactions(
    TransactionFilter filter, {
    int? limit,
    Map<String, String> categoryNamesById = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<TransactionModel?> watchTransactionById(String id) =>
      Stream.value(null);

  @override
  Future<Result<TransactionModel>> updateTransaction({
    required String id,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> deleteTransaction(String id) async =>
      const Result.success(null);

  @override
  Stream<TransactionSummary> watchSummary({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(
        const TransactionSummary(
          totalIncome: 12000000,
          totalExpense: 3500000,
          count: 5,
        ),
      );

  @override
  Stream<List<CategoryExpenseTotal>> watchCategoryTotalsByType({
    required DateTime start,
    required DateTime end,
    required TransactionType type,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<List<CategoryExpenseTotal>> watchExpenseTotalsByCategory({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const [
        CategoryExpenseTotal(
          categoryId: 'cat-food',
          totalAmount: 2100000,
          transactionCount: 3,
        ),
      ]);

  @override
  Stream<List<CashFlowBucket>> watchCashFlowBuckets({
    required DateTime start,
    required DateTime end,
    required TimeGranularity granularity,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<List<TransactionModel>> watchTopExpenses({
    required DateTime start,
    required DateTime end,
    int limit = 5,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<List<TransactionModel>> watchRecentTransactions({int limit = 5}) =>
      Stream.value(const []);
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN', null);
  });

  final now = DateTime(2026, 12, 23, 10, 0);

  List<WalletWithBalance> sampleWallets() => [
        WalletWithBalance(
          wallet: WalletModel(
            id: 'w-cash',
            userId: null,
            name: 'Tiền mặt',
            type: WalletType.cash,
            initialBalance: 2000000,
            colorHex: '#0F766E',
            iconKey: 'payments',
            isArchived: false,
            sortOrder: 0,
            createdAt: now,
            updatedAt: now,
          ),
          currentBalance: 2000000,
          hasTransactions: false,
        ),
        WalletWithBalance(
          wallet: WalletModel(
            id: 'w-bank',
            userId: null,
            name: 'Techcombank',
            type: WalletType.bank,
            initialBalance: 10000000,
            colorHex: '#1D4ED8',
            iconKey: 'account_balance',
            isArchived: false,
            sortOrder: 1,
            createdAt: now,
            updatedAt: now,
          ),
          currentBalance: 10000000,
          hasTransactions: false,
        ),
      ];

  List<CategoryModel> sampleCategories() => [
        CategoryModel(
          id: 'cat-food',
          userId: null,
          name: 'Ăn uống',
          type: CategoryType.expense,
          iconKey: 'restaurant',
          colorHex: '#C2410C',
          isDefault: true,
          isArchived: false,
          sortOrder: 0,
          createdAt: now,
          updatedAt: now,
        ),
        CategoryModel(
          id: 'cat-move',
          userId: null,
          name: 'Di chuyển',
          type: CategoryType.expense,
          iconKey: 'directions_car',
          colorHex: '#0369A1',
          isDefault: true,
          isArchived: false,
          sortOrder: 1,
          createdAt: now,
          updatedAt: now,
        ),
        CategoryModel(
          id: kDefaultOtherExpenseCategoryId,
          userId: null,
          name: 'Khác',
          type: CategoryType.expense,
          iconKey: 'category',
          colorHex: '#475569',
          isDefault: true,
          isArchived: false,
          sortOrder: 9,
          createdAt: now,
          updatedAt: now,
        ),
        CategoryModel(
          id: 'cat-salary',
          userId: null,
          name: 'Lương',
          type: CategoryType.income,
          iconKey: 'payments',
          colorHex: '#15803D',
          isDefault: true,
          isArchived: false,
          sortOrder: 0,
          createdAt: now,
          updatedAt: now,
        ),
        CategoryModel(
          id: kDefaultOtherIncomeCategoryId,
          userId: null,
          name: 'Khác',
          type: CategoryType.income,
          iconKey: 'category',
          colorHex: '#475569',
          isDefault: true,
          isArchived: false,
          sortOrder: 9,
          createdAt: now,
          updatedAt: now,
        ),
      ];

  Widget buildHarness({
    Key? scopeKey,
    required _RecordingTransactionRepository txRepo,
    required _InMemoryAiChatRepository chatRepo,
    List<WalletWithBalance>? wallets,
    AiAssistantTab initialTab = AiAssistantTab.nlp,
    bool darkMode = false,
    Size screenSize = const Size(430, 932),
  }) {
    final activeWallets = wallets ?? sampleWallets();
    final activeCategories = sampleCategories();
    const network = _FakeNetworkStatusService(true);
    final fakeGemini = _FakeUnconfiguredGeminiClient();

    return ProviderScope(
      key: scopeKey,
      retry: (_, _) => null,
      overrides: [
        transactionRepositoryProvider.overrideWithValue(txRepo),
        aiChatRepositoryProvider.overrideWithValue(chatRepo),
        aiNlpParserServiceProvider.overrideWithValue(
          GeminiNlpParserService(
            geminiClient: fakeGemini,
            networkStatus: network,
          ),
        ),
        aiChatResponderServiceProvider.overrideWithValue(
          GeminiChatService(
            geminiClient: fakeGemini,
            networkStatus: network,
          ),
        ),
        aiInsightServiceProvider.overrideWithValue(
          GeminiInsightService(
            geminiClient: fakeGemini,
            networkStatus: network,
          ),
        ),
        voiceInputServiceProvider.overrideWithValue(
          const StubVoiceInputService(isWebOverride: false),
        ),
        walletsProvider.overrideWith((_) => Stream.value(activeWallets)),
        archivedWalletsProvider.overrideWith((_) => Stream.value(const [])),
        categoriesProvider.overrideWith((_) => Stream.value(activeCategories)),
        archivedCategoriesProvider.overrideWith((_) => Stream.value(const [])),
        currentMonthSummaryProvider.overrideWithValue(
          const AsyncData(
            TransactionSummary(
              totalIncome: 12000000,
              totalExpense: 3500000,
              count: 5,
            ),
          ),
        ),
        budgetsWithProgressProvider.overrideWithValue(
          AsyncData([
            BudgetWithProgress(
              budget: BudgetModel(
                id: 'b-food',
                categoryId: 'cat-food',
                amountLimit: 2500000,
                startMonth: DateTime(2026, 12, 1),
                createdAt: now,
                updatedAt: now,
              ),
              spentAmount: 2100000,
              progress: 0.84,
              remainingAmount: 400000,
              status: BudgetProgressStatus.warning,
            ),
          ]),
        ),
        goalsProvider.overrideWith(
          (_) => Stream.value([
            SavingGoalModel(
              id: 'g1',
              name: 'Quỹ dự phòng',
              targetAmount: 10000000,
              currentAmount: 4000000,
              iconKey: 'savings',
              colorHex: '#0F766E',
              isCompleted: false,
              createdAt: now,
              updatedAt: now,
            ),
          ]),
        ),
      ],
      child: MaterialApp(
        theme: darkMode ? AppTheme.dark() : AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(size: screenSize),
          child: AiAssistantScreen(initialTab: initialTab),
        ),
      ),
    );
  }

  testWidgets('AppRoutes.aiAssistantPath và AiAssistantTab.fromQuery hoạt động đúng', (
    tester,
  ) async {
    expect(AppRoutes.aiAssistant, '/ai-assistant');
    expect(AppRoutes.aiAssistantPath(), '/ai-assistant');
    expect(
      AppRoutes.aiAssistantPath(tab: 'chat'),
      '/ai-assistant?tab=chat',
    );
    expect(AiAssistantTab.fromQuery('nlp'), AiAssistantTab.nlp);
    expect(AiAssistantTab.fromQuery('chat'), AiAssistantTab.chat);
    expect(AiAssistantTab.fromQuery('insights'), AiAssistantTab.insights);
    expect(AiAssistantTab.fromQuery('unknown'), AiAssistantTab.nlp);
  });

  testWidgets(
    'US1: tách đa khoản NLP -> mở sửa draft -> bỏ chọn 1 khoản -> lưu hàng loạt',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final txRepo = _RecordingTransactionRepository();
      final chatRepo = _InMemoryAiChatRepository();
      addTearDown(chatRepo.dispose);

      await tester.pumpWidget(buildHarness(txRepo: txRepo, chatRepo: chatRepo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'Sáng ăn phở 45k, đổ xăng 80k, chiều nhận lương 12tr',
      );
      await tester.pump();

      await tester.tap(find.text('Phân tích AI'));
      await tester.pumpAndSettle();

      expect(find.text('Bản nháp chờ xác nhận (3)'), findsOneWidget);
      expect(find.text('AI gợi ý'), findsNWidgets(3));
      expect(find.text('Lưu đã chọn (3)'), findsOneWidget);

      // Mở sheet sửa draft đầu tiên và đổi số tiền từ 45k -> 50k.
      await tester.ensureVisible(find.text('Sửa').first);
      await tester.tap(find.text('Sửa').first);
      await tester.pumpAndSettle();

      expect(find.text('Chỉnh sửa bản nháp AI'), findsOneWidget);
      final sheetAmountField = find
          .descendant(
            of: find.byType(NlpDraftEditSheet),
            matching: find.byType(TextFormField),
          )
          .first;
      await tester.enterText(sheetAmountField, '50000');
      await tester.pump();
      await tester.ensureVisible(find.text('Cập nhật nháp'));
      await tester.tap(find.text('Cập nhật nháp'));
      await tester.pumpAndSettle();

      expect(find.text('-50.000\u00A0₫'), findsOneWidget);

      // Bỏ chọn khoản thứ hai trước khi lưu hàng loạt.
      await tester.ensureVisible(find.byType(Checkbox).at(1));
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pumpAndSettle();

      expect(find.text('Lưu đã chọn (2)'), findsOneWidget);

      await tester.ensureVisible(find.text('Lưu đã chọn (2)'));
      await tester.tap(find.text('Lưu đã chọn (2)'));
      await tester.pumpAndSettle();

      expect(txRepo.createdCalls.length, 2);
      expect(txRepo.createdCalls.first.amount, 50000);
      expect(txRepo.createdCalls.first.source, TransactionSource.nlp);
      expect(txRepo.createdCalls[1].source, TransactionSource.nlp);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'US4: hiện empty state khi chưa có ví và fallback micro an toàn',
    (tester) async {
      final txRepo = _RecordingTransactionRepository();
      final chatRepo = _InMemoryAiChatRepository();
      addTearDown(chatRepo.dispose);

      await tester.pumpWidget(
        buildHarness(txRepo: txRepo, chatRepo: chatRepo, wallets: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chưa có ví hoạt động'), findsOneWidget);
      expect(find.text('Tạo ví mới'), findsOneWidget);

      // Có ví -> bấm nút micro hiển thị hướng dẫn dùng micro bàn phím an toàn.
      await tester.pumpWidget(
        buildHarness(
          scopeKey: const ValueKey('with-wallets'),
          txRepo: txRepo,
          chatRepo: chatRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Nhập bằng giọng nói'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Gboard'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'US2: Chatbot gửi chip gợi ý, hỏi tự do và xóa lịch sử có AppDialog xác nhận',
    (tester) async {
      final txRepo = _RecordingTransactionRepository();
      final chatRepo = _InMemoryAiChatRepository();
      addTearDown(chatRepo.dispose);

      await tester.pumpWidget(
        buildHarness(
          txRepo: txRepo,
          chatRepo: chatRepo,
          initialTab: AiAssistantTab.chat,
        ),
      );
      await tester.pumpAndSettle();

      // 4 chip gợi ý hiển thị ở trạng thái trống.
      for (final suggestion in kAiChatQuickSuggestions) {
        expect(find.text(suggestion), findsOneWidget);
      }

      // Chạm chip gợi ý đầu tiên -> lưu tin nhắn user + assistant.
      await tester.tap(find.text(kAiChatQuickSuggestions.first));
      await tester.pumpAndSettle();

      expect(find.text('Trả lời cục bộ'), findsOneWidget);
      expect(find.text('Trợ lý SpendWise'), findsOneWidget);

      // Gửi thêm câu hỏi tự do.
      await tester.enterText(
        find.byType(TextFormField).last,
        'Ngân sách ăn uống thế nào?',
      );
      await tester.tap(find.byTooltip('Gửi câu hỏi'));
      await tester.pumpAndSettle();

      expect(find.text('Ngân sách ăn uống thế nào?'), findsOneWidget);
      expect(find.text('Xóa lịch sử'), findsOneWidget);

      // Xóa lịch sử kèm hộp thoại AppDialog xác nhận.
      await tester.tap(find.text('Xóa lịch sử'));
      await tester.pumpAndSettle();

      expect(find.text('Xóa lịch sử hội thoại?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Xóa lịch sử'));
      await tester.pumpAndSettle();

      expect(
        find.text('Hỏi đáp tài chính từ dữ liệu thật của bạn'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'US3 + Responsive Desktop Dark: Tab Phân tích hiển thị chỉ số thật, báo cáo fallback và nút Làm mới',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final txRepo = _RecordingTransactionRepository();
      final chatRepo = _InMemoryAiChatRepository();
      addTearDown(chatRepo.dispose);

      await tester.pumpWidget(
        buildHarness(
          txRepo: txRepo,
          chatRepo: chatRepo,
          initialTab: AiAssistantTab.insights,
          darkMode: true,
          screenSize: const Size(1280, 800),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tóm tắt thực tế tháng này'), findsOneWidget);
      expect(find.text('+12.000.000\u00A0₫'), findsOneWidget);
      expect(find.text('-3.500.000\u00A0₫'), findsOneWidget);
      expect(find.text('Ngân sách cần chú ý (>= 80%)'), findsOneWidget);
      expect(find.text('Điểm nổi bật'), findsOneWidget);
      expect(find.text('Khuyến nghị tiết kiệm'), findsOneWidget);

      await tester.ensureVisible(find.text('Làm mới'));
      await tester.tap(find.text('Làm mới'));
      await tester.pumpAndSettle();

      expect(find.text('Điểm nổi bật'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

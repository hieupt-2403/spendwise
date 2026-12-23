import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/ai/gemini_client.dart';
import 'package:spendwise/core/ai/gemini_models.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/platform/network_status_service.dart';
import 'package:spendwise/features/ai_assistant/data/gemini_chat_service.dart';
import 'package:spendwise/features/ai_assistant/data/gemini_insight_service.dart';
import 'package:spendwise/features/ai_assistant/data/gemini_nlp_parser_service.dart';
import 'package:spendwise/features/ai_assistant/domain/ai_chat_message_model.dart';
import 'package:spendwise/features/ai_assistant/domain/financial_context_snapshot.dart';
import 'package:spendwise/features/ai_assistant/domain/local_financial_advisor.dart';
import 'package:spendwise/features/ai_assistant/domain/nlp_transaction_draft.dart';
import 'package:spendwise/features/ai_assistant/domain/spending_insight_report.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

class _FakeNetworkStatusService implements NetworkStatusService {
  _FakeNetworkStatusService({this.online = true});

  bool online;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> watchIsOnline() => Stream.value(online);
}

class _FakeGeminiClient implements GeminiClient {
  _FakeGeminiClient({
    this.configured = true,
    this.handler,
  });

  bool configured;
  Result<GeminiGenerateResponse> Function(GeminiGenerateRequest request)?
      handler;
  final List<GeminiGenerateRequest> capturedRequests = [];

  @override
  bool get isConfigured => configured;

  @override
  Future<Result<GeminiGenerateResponse>> generateContent(
    GeminiGenerateRequest request, {
    Duration? timeout,
  }) async {
    capturedRequests.add(request);
    if (handler != null) {
      return handler!(request);
    }
    return const Result.success(GeminiGenerateResponse(text: '{}'));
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
  }) {
    return generateContent(
      GeminiGenerateRequest(
        model: model,
        contents: contents,
        systemInstruction: systemInstruction,
        generationConfig: GeminiGenerationConfig(
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
          responseMimeType: 'application/json',
          responseSchema: responseSchema,
        ),
      ),
      timeout: timeout,
    );
  }

  @override
  Future<Result<GeminiGenerateResponse>> generateText({
    required List<GeminiContent> contents,
    GeminiContent? systemInstruction,
    String? model,
    double temperature = 0.4,
    int maxOutputTokens = 2048,
    Duration? timeout,
  }) {
    return generateContent(
      GeminiGenerateRequest(
        model: model,
        contents: contents,
        systemInstruction: systemInstruction,
        generationConfig: GeminiGenerationConfig(
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
        ),
      ),
      timeout: timeout,
    );
  }
}

void main() {
  final now = DateTime(2026, 12, 23, 15, 0);

  final wallets = [
    WalletModel(
      id: 'w-cash',
      userId: null,
      name: 'Tiền mặt',
      type: WalletType.cash,
      initialBalance: 1000000,
      colorHex: '#0F766E',
      iconKey: 'payments',
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    ),
    WalletModel(
      id: 'w-tcb',
      userId: null,
      name: 'Techcombank',
      type: WalletType.bank,
      initialBalance: 5000000,
      colorHex: '#0369A1',
      iconKey: 'account_balance',
      isArchived: false,
      sortOrder: 1,
      createdAt: now,
      updatedAt: now,
    ),
  ];

  final categories = [
    CategoryModel(
      id: '00000000-0000-4000-8000-000000000001',
      userId: null,
      name: 'Ăn uống',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorHex: '#C2410C',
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
      sortOrder: 10,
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
      sortOrder: 11,
      createdAt: now,
      updatedAt: now,
    ),
  ];

  final sampleSnapshot = FinancialContextSnapshot(
    generatedAt: now,
    totalAssets: 15500000,
    monthIncome: 12000000,
    monthExpense: 6200000,
    previousMonthExpense: 5000000,
    wallets: const [
      WalletBalanceBrief(
        name: 'Tiền mặt',
        typeLabel: 'Tiền mặt',
        currentBalance: 1500000,
      ),
      WalletBalanceBrief(
        name: 'Techcombank',
        typeLabel: 'Ngân hàng',
        currentBalance: 14000000,
      ),
    ],
    topExpenseCategories: const [
      CategorySpendBrief(
        categoryName: 'Ăn uống',
        totalAmount: 3200000,
        transactionCount: 18,
        percentage: 51.6,
      ),
      CategorySpendBrief(
        categoryName: 'Di chuyển',
        totalAmount: 1200000,
        transactionCount: 9,
        percentage: 19.4,
      ),
    ],
    topExpenses: [
      ExpenseHighlightBrief(
        categoryName: 'Ăn uống',
        amount: 650000,
        occurredAt: DateTime(2026, 12, 20),
        note: 'Liên hoan nhóm',
      ),
    ],
    budgets: const [
      BudgetStatusBrief(
        categoryName: 'Ăn uống',
        limitAmount: 3000000,
        spentAmount: 3200000,
        progressRatio: 1.066,
      ),
      BudgetStatusBrief(
        categoryName: 'Di chuyển',
        limitAmount: 1400000,
        spentAmount: 1200000,
        progressRatio: 0.857,
      ),
    ],
    goals: [
      GoalStatusBrief(
        name: 'Quỹ dự phòng',
        targetAmount: 20000000,
        currentAmount: 8000000,
        targetDate: DateTime(2027, 6, 1),
      ),
    ],
  );

  group('GeminiNlpParserService', () {
    test('parse JSON từ Gemini và sanitize amount, ngày tương lai, categoryId lạ',
        () async {
      final gemini = _FakeGeminiClient(
        handler: (_) => const Result.success(
          GeminiGenerateResponse(
            text: '''
```json
{
  "transactions": [
    {
      "type": "expense",
      "amount": 9999999999999,
      "walletId": "w-cash",
      "categoryId": "unknown-category",
      "occurredDate": "2099-12-31",
      "note": "  Ăn trưa   nhóm  "
    }
  ]
}
```
''',
          ),
        ),
      );
      final service = GeminiNlpParserService(
        geminiClient: gemini,
        networkStatus: _FakeNetworkStatusService(online: true),
      );

      final result = await service.parseTransactions(
        rawText: 'Ăn trưa nhóm 45k',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );

      expect(result.isSuccess, isTrue);
      final parsed = result.dataOrNull!;
      expect(parsed.parseSource, NlpParseSource.gemini);
      expect(parsed.drafts.length, 1);
      final draft = parsed.drafts.single;
      expect(draft.amount, TransactionConstraints.maxAmount);
      expect(draft.categoryId, kDefaultOtherExpenseCategoryId);
      expect(draft.occurredAt, now);
      expect(draft.note, 'Ăn trưa nhóm');
      expect(gemini.capturedRequests.length, 1);
    });

    test('tự động fallback sang parser cục bộ khi offline hoặc thiếu API key',
        () async {
      final geminiNoKey = _FakeGeminiClient(configured: false);
      final offlineService = GeminiNlpParserService(
        geminiClient: geminiNoKey,
        networkStatus: _FakeNetworkStatusService(online: true),
      );

      final noKeyRes = await offlineService.parseTransactions(
        rawText: 'Ăn phở 45k',
        wallets: wallets,
        categories: categories,
        defaultWalletId: 'w-cash',
        referenceNow: now,
      );
      expect(geminiNoKey.capturedRequests, isEmpty);
      expect(noKeyRes.dataOrNull!.parseSource, NlpParseSource.localFallback);
      expect(noKeyRes.dataOrNull!.drafts.single.amount, 45000);
      expect(noKeyRes.dataOrNull!.noticeMessage, isNotEmpty);

      final geminiConfigured = _FakeGeminiClient(configured: true);
      final noNetService = GeminiNlpParserService(
        geminiClient: geminiConfigured,
        networkStatus: _FakeNetworkStatusService(online: false),
      );
      final noNetRes = await noNetService.parseTransactions(
        rawText: 'Đổ xăng 80k',
        wallets: wallets,
        categories: categories,
        defaultWalletId: 'w-cash',
        referenceNow: now,
      );
      expect(geminiConfigured.capturedRequests, isEmpty);
      expect(noNetRes.dataOrNull!.parseSource, NlpParseSource.localFallback);
      expect(noNetRes.dataOrNull!.drafts.single.amount, 80000);
    });

    test('fallback an toàn khi Gemini lỗi 429, timeout hoặc JSON hỏng (không lộ lỗi thô)',
        () async {
      for (final scenario in <Result<GeminiGenerateResponse>>[
        const Result.failure(
          AppException(
            message: 'RAW_429_SECRET_KEY_LEAK',
            type: AppErrorType.aiService,
          ),
        ),
        const Result.failure(
          AppException(
            message: 'TimeoutException raw stack',
            type: AppErrorType.timeout,
          ),
        ),
        const Result.success(GeminiGenerateResponse(text: 'not valid json')),
        const Result.success(GeminiGenerateResponse(text: '{"transactions":[]}')),
      ]) {
        final gemini = _FakeGeminiClient(handler: (_) => scenario);
        final service = GeminiNlpParserService(
          geminiClient: gemini,
          networkStatus: _FakeNetworkStatusService(online: true),
        );

        final res = await service.parseTransactions(
          rawText: 'Cà phê 35k',
          wallets: wallets,
          categories: categories,
          defaultWalletId: 'w-cash',
          referenceNow: now,
        );

        expect(res.isSuccess, isTrue);
        final data = res.dataOrNull!;
        expect(data.parseSource, NlpParseSource.localFallback);
        expect(data.drafts.single.amount, 35000);
        expect(data.noticeMessage, isNot(contains('RAW_429_SECRET_KEY_LEAK')));
        expect(data.noticeMessage, isNot(contains('TimeoutException')));
      }
    });
  });

  group('GeminiChatService & LocalFinancialAdvisor', () {
    test('FinancialContextSnapshot.toPromptText xuất đúng số liệu và không chứa PII',
        () {
      final prompt = sampleSnapshot.toPromptText();
      expect(prompt, contains('15.500.000'));
      expect(prompt, contains('Ăn uống'));
      expect(prompt, contains('Quỹ dự phòng'));
      expect(prompt, isNot(contains('@')));
      expect(prompt, isNot(contains('user_id')));
    });

    test('chỉ gửi tối đa 10 tin nhắn lịch sử gần nhất kèm câu hỏi hiện tại',
        () async {
      final gemini = _FakeGeminiClient(
        handler: (_) => const Result.success(
          GeminiGenerateResponse(text: 'Tháng này bạn đã chi 6.200.000 ₫.'),
        ),
      );
      final service = GeminiChatService(
        geminiClient: gemini,
        networkStatus: _FakeNetworkStatusService(online: true),
      );

      final history = List<AiChatMessageModel>.generate(
        15,
        (i) => AiChatMessageModel(
          id: 'm-$i',
          role: i.isEven ? AiChatRole.user : AiChatRole.assistant,
          content: 'Tin nhắn số $i',
          createdAt: now.add(Duration(minutes: i)),
          updatedAt: now.add(Duration(minutes: i)),
        ),
      );

      final res = await service.reply(
        question: 'Tháng này tôi chi bao nhiêu?',
        snapshot: sampleSnapshot,
        recentMessages: history,
      );

      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull!.isFallback, isFalse);

      final sent = gemini.capturedRequests.single;
      // 10 tin lịch sử gần nhất (từ m-5..m-14) + 1 câu hỏi hiện tại = 11 parts
      expect(sent.contents.length, 11);
      final sentTexts = sent.contents
          .map((c) => (c.parts.first as GeminiTextPart).text)
          .toList();
      expect(sentTexts.first, 'Tin nhắn số 5');
      expect(sentTexts.contains('Tin nhắn số 0'), isFalse);
      expect(sentTexts.contains('Tin nhắn số 4'), isFalse);
      expect(sentTexts.last, 'Tháng này tôi chi bao nhiêu?');
    });

    test('fallback LocalFinancialAdvisor khi offline / lỗi Gemini và trả lời đúng dữ liệu thật',
        () async {
      final offlineChat = GeminiChatService(
        geminiClient: _FakeGeminiClient(
          handler: (_) => const Result.failure(
            AppException(message: '429', type: AppErrorType.aiService),
          ),
        ),
        networkStatus: _FakeNetworkStatusService(online: false),
      );

      final replyRes = await offlineChat.reply(
        question: 'Danh mục nào chi nhiều nhất tháng này?',
        snapshot: sampleSnapshot,
        recentMessages: const [],
      );

      expect(replyRes.isSuccess, isTrue);
      expect(replyRes.dataOrNull!.isFallback, isTrue);
      expect(replyRes.dataOrNull!.text, contains('Ăn uống'));
      expect(replyRes.dataOrNull!.text, contains('3.200.000'));

      const advisor = LocalFinancialAdvisor();
      expect(
        advisor.replyToQuestion('Ngân sách tháng này thế nào?', sampleSnapshot),
        contains('Vượt ngưỡng'),
      );
      expect(
        advisor.replyToQuestion('Mục tiêu tiết kiệm còn bao nhiêu?', sampleSnapshot),
        contains('Quỹ dự phòng'),
      );
      expect(
        advisor.replyToQuestion('Số dư các ví hiện tại?', sampleSnapshot),
        contains('15.500.000'),
      );
      expect(
        advisor.replyToQuestion('Gợi ý cắt giảm chi tiêu', sampleSnapshot),
        contains('Ăn uống'),
      );
    });
  });

  group('GeminiInsightService', () {
    test('trả về SpendingInsightReport từ Gemini JSON hợp lệ', () async {
      final gemini = _FakeGeminiClient(
        handler: (_) => const Result.success(
          GeminiGenerateResponse(
            text: '''
{
  "headline": "Ngân sách Ăn uống đã vượt 6.6%",
  "highlights": ["Tổng thu đạt 12.000.000 ₫"],
  "warnings": ["Ăn uống vượt hạn mức 200.000 ₫"],
  "recommendations": ["Giảm đặt đồ ăn ngoài 2 bữa/tuần"],
  "savingPotentialVnd": 600000,
  "severity": "critical"
}
''',
          ),
        ),
      );
      final service = GeminiInsightService(
        geminiClient: gemini,
        networkStatus: _FakeNetworkStatusService(online: true),
        nowGetter: () => now,
      );

      final res = await service.generateInsights(snapshot: sampleSnapshot);
      expect(res.isSuccess, isTrue);
      final report = res.dataOrNull!;
      expect(report.source, InsightSource.gemini);
      expect(report.severity, InsightSeverity.critical);
      expect(report.savingPotentialVnd, 600000);
      expect(report.warnings.single, contains('200.000'));
    });

    test('fallback LocalFinancialAdvisor.buildLocalInsights khi lỗi JSON hoặc offline',
        () async {
      final service = GeminiInsightService(
        geminiClient: _FakeGeminiClient(
          handler: (_) => const Result.success(
            GeminiGenerateResponse(text: '{bad json'),
          ),
        ),
        networkStatus: _FakeNetworkStatusService(online: true),
        nowGetter: () => now,
      );

      final res = await service.generateInsights(snapshot: sampleSnapshot);
      expect(res.isSuccess, isTrue);
      final report = res.dataOrNull!;
      expect(report.source, InsightSource.localFallback);
      expect(report.severity, InsightSeverity.critical);
      expect(report.warnings, isNotEmpty);
      expect(report.savingPotentialVnd, greaterThan(0));
      expect(report.noticeMessage, isNotEmpty);
    });
  });
}

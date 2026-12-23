# Implementation Plan: Trợ lý AI NLP & Chatbot Chi tiêu (`003-ai-nlp-assistant`)

**Spec**: `specs/003-ai-nlp-assistant/spec.md` | **Branch**: `feat/duong-ai-nlp-assistant` | **Date**: `2026-12-23`

## Ràng buộc kỹ thuật khóa cứng

- **Dependencies**: Không sửa `pubspec.yaml` (dùng `http: ^1.7.0`, `flutter_riverpod`, `go_router`, `drift`, `connectivity_plus`, `intl`, `equatable`).
- **Database & Core AI giữ nguyên**: Không đổi `AppDatabase.schemaVersion = 1`; không sửa `lib/core/ai/gemini_client.dart`, `lib/core/config/app_config.dart`, `lib/core/database/daos/ai_chat_messages_dao.dart`.
- **Chuẩn UI & Kiến trúc**: Feature-first (`lib/features/ai_assistant/{domain,data,presentation}`), tuân thủ `constitution.md` (I–VII) và `design-system/spendwise/MASTER.md`.

## Cấu trúc mã nguồn mục tiêu

### 1. Platform Abstraction (`lib/core/platform/`)
- `voice_input_service.dart` (+ export trong `platform_services.dart`):
  - `VoiceListenOutcome` (`status`: `recognized` | `cancelled` | `unsupported`, `transcript`, `message`).
  - `abstract interface class VoiceInputService` (`isAvailable()`, `listenOnce()`).
  - `StubVoiceInputService`: trả `unsupported` kèm hướng dẫn tiếng Việt dùng micro bàn phím hệ thống (Gboard/OS dictation) trên cả Web (`kIsWeb`) và Android.
  - `voiceInputServiceProvider` (`Provider<VoiceInputService>`).

### 2. Domain Layer (`lib/features/ai_assistant/domain/`)
- `ai_chat_message_model.dart`:
  - `enum AiChatRole { user('user'), assistant('assistant') }`
  - `class AiChatMessageModel extends Equatable` (`id`, `userId`, `role`, `content`, `createdAt`, `updatedAt`, `deletedAt`)
- `nlp_transaction_draft.dart`:
  - `enum NlpParseSource { gemini, localFallback }`
  - `class NlpTransactionDraft extends Equatable` (`localId`, `type`, `amount`, `walletId`, `toWalletId`, `categoryId`, `occurredAt`, `note`, `source`, `isSelected`, `confidenceLabel`, `matchedCategoryName`, `matchedWalletName`)
  - `class NlpParseResult extends Equatable` (`drafts`, `parseSource`, `noticeMessage`)
- `financial_context_snapshot.dart`:
  - `WalletBalanceBrief`, `CategorySpendBrief`, `BudgetStatusBrief`, `GoalStatusBrief`
  - `class FinancialContextSnapshot extends Equatable` (`generatedAt`, `totalAssets`, `monthIncome`, `monthExpense`, `previousMonthExpense`, `wallets`, `topExpenseCategories`, `topExpenses`, `budgets`, `goals`)
  - Phương thức `String toPromptText()` xuất ngữ cảnh gọn, không chứa PII/ID nhạy cảm.
- `spending_insight_report.dart`:
  - `enum InsightSeverity { positive, warning, critical }`
  - `enum InsightSource { gemini, localFallback }`
  - `class SpendingInsightReport extends Equatable` (`headline`, `highlights`, `warnings`, `recommendations`, `savingPotentialVnd`, `severity`, `source`, `generatedAt`, `noticeMessage`)
- `ai_assistant_repository.dart`:
  - `abstract interface class AiChatRepository` (`watchMessages()`, `appendMessage()`, `clearHistory()`)
  - `abstract interface class AiNlpParserService` (`parseTransactions(...)`)
  - `abstract interface class AiChatResponderService` (`reply(...)`)
  - `abstract interface class AiInsightService` (`generateInsights(...)`)
- `vietnamese_nlp_fallback_parser.dart`:
  - Pure Dart parser sử dụng `normalizeVietnamese` (`lib/core/utils/vietnamese_text_normalizer.dart`).
  - Tách nhiều vế theo dấu phẩy/chấm phẩy/xuống dòng/`rồi`/`và` (chỉ tách khi mỗi vế có số tiền riêng để tránh tách nhầm ghi chú).
  - Nhận diện số tiền (`45k`, `1.5tr`, `2 triệu`, `500 nghìn`, `500 ngàn`, `2 củ`, `3 xị`, `120.000đ`), ngày (`hôm nay`, `hôm qua`, `hôm kia`, `dd/MM`, `dd/MM/yyyy` và kẹp tương lai), loại (`transfer`, `income`, `expense`), map danh mục (ưu tiên theo tên danh mục hiện có -> từ khóa tiếng Việt -> `"Khác"` `kDefaultOtherExpenseCategoryId` / `kDefaultOtherIncomeCategoryId`) và map ví (tên ví -> mặc định `defaultWalletId`).
- `local_financial_advisor.dart`:
  - Pure Dart `replyToQuestion(question, snapshot)` theo từ khóa/chỉ số thật (tổng tài sản, thu/chi, danh mục cao nhất, ngân sách cảnh báo/vượt, mục tiêu tiết kiệm, gợi ý cắt giảm).
  - `buildLocalInsights(snapshot, {String? noticeMessage})` tạo `SpendingInsightReport` định lượng chính xác 100% từ `snapshot`.

### 3. Data Layer (`lib/features/ai_assistant/data/`)
- `ai_json_extractor.dart`:
  - Tách JSON object `{...}` hoặc array `[...]` từ phản hồi có thể kèm markdown fence ```` ```json ... ``` ````.
- `drift_ai_chat_repository.dart`:
  - Bọc `AiChatMessagesDao` (`watchAll()`, `insertMessage()`, `softDeleteAll()`).
  - Dùng `UuidGenerator.v4()`, `DateTime.now().toUtc()`, `currentUserIdGetter()`, `syncStatus: const Value(SyncStatus.pending)`.
- `gemini_nlp_parser_service.dart`:
  - Kiểm tra `NetworkStatusService.isOnline()` & `GeminiClient.isConfigured`; nếu không sẵn sàng gọi thẳng `VietnameseNlpFallbackParser`.
  - Gọi `GeminiClient.generateJson` với `responseSchema` chặt, `temperature: 0.1`, truyền danh sách rút gọn ví active & danh mục active (tên + loại + id) và ngày hiện tại.
  - Sanitize & clamp mọi draft trả về (`amount` trong `TransactionConstraints.minAmount..maxAmount`, `occurredAt <= now`, `note <= TransactionConstraints.maxNoteLength`, kiểm tra `walletId`/`toWalletId`/`categoryId` hợp lệ). Nếu Gemini trả failure hoặc 0 draft hợp lệ -> fallback `VietnameseNlpFallbackParser` kèm notice thân thiện.
- `gemini_chat_service.dart`:
  - Nếu offline / `!isConfigured` -> trả lời ngay qua `LocalFinancialAdvisor` kèm notice.
  - Chuyển tối đa **10 tin nhắn gần nhất** (`recentMessages`) thành `List<GeminiContent>` (`role: 'user' | 'model'`) + câu hỏi hiện tại + `systemInstruction` chứa `FinancialContextSnapshot.toPromptText()`.
  - Gọi `GeminiClient.generateText`; khi lỗi/timeout/rate limit -> fallback `LocalFinancialAdvisor`.
- `gemini_insight_service.dart`:
  - Gọi `GeminiClient.generateJson` với `responseSchema` cho `SpendingInsightReport`; khi offline / `!isConfigured` / JSON lỗi -> fallback `LocalFinancialAdvisor.buildLocalInsights`.

### 4. Presentation Layer, Routing & Entry Points
- `providers/ai_assistant_providers.dart`:
  - `financialContextSnapshotProvider`: kết hợp dữ liệu từ `totalAssetsProvider`, `walletsProvider`, `currentMonthSummaryProvider`, `categoryExpenseTotalsProvider`, `topExpensesProvider`, `budgetsWithProgressProvider`, `goalsProvider` (từ `010`, `011`, `020`, `021`).
  - `aiChatMessagesProvider`: stream từ `AiChatRepository.watchMessages()`.
  - `NlpQuickEntryController`, `AiChatController`, `AiInsightController`.
- `screens/ai_assistant_screen.dart` & `widgets/`:
  - 3 tab: `Nhập nhanh` (`NlpQuickEntryTab`, `NlpDraftCard` dùng `TransactionTileVariant.aiDraft`, `NlpDraftEditSheet`), `Hỏi đáp` (`AiChatTab`, `AiChatBubble`), `Phân tích` (`AiInsightsTab`).
  - Hỗ trợ `initialTab` (`nlp`, `chat`, `insights`), Light/Dark mode, Mobile 1 cột / Tablet-Web `maxWidth = ResponsiveBreakpoints.maxContentWidth`.
- Routing (`lib/core/router/routes.dart`, `app_router.dart`):
  - `AppRoutes.aiAssistant = '/ai-assistant'`, `aiAssistantPath({String? tab})`.
- Entry points:
  - `OverviewBalanceCard` / `DashboardScreen`: nút phụ `Nhập AI` cạnh `Nhập nhanh`.
  - `TransactionsScreen`: icon/button `Nhập AI` trên header/filter bar.
  - `SettingsScreen`: thẻ `Trợ lý AI & Nhập thông minh` điều hướng tới `/ai-assistant`.

## Contracts tái sử dụng từ các module trước
- `TransactionRepository.createTransaction` (`011`), `TransactionSource.nlp`, `TransactionSource.voice`, `TransactionConstraints`.
- `kDefaultOtherExpenseCategoryId` (`...0010`), `kDefaultOtherIncomeCategoryId` (`...0011`) (`010`).
- `AiChatMessagesDao` (`001`), `GeminiClient` (`lib/core/ai/`), `NetworkStatusService` (`001`), `normalizeVietnamese` (`011`), `UuidGenerator.v4()`.

# Tasks: Trợ lý AI NLP & Chatbot Chi tiêu (`003-ai-nlp-assistant`)

**Input**: `specs/003-ai-nlp-assistant/spec.md`, `specs/003-ai-nlp-assistant/plan.md`
**Constraints**: Không thêm package vào `pubspec.yaml`; không đổi `AppDatabase.schemaVersion = 1`; không sửa `lib/core/ai/gemini_client.dart`, `lib/core/config/app_config.dart`, `lib/core/database/daos/ai_chat_messages_dao.dart`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Có thể thực hiện song song (khác tệp, không phụ thuộc task chưa xong).
- **[Story]**: `[US1]` NLP Quick Entry, `[US2]` AI Chatbot, `[US3]` Spending Insights, `[US4]` Voice & UI Integration.

---

## Đợt 2 — Core Platform, Domain, Data & Unit Tests (`T001`–`T012`)

- [x] T001 [P] [US4] Tạo abstraction `VoiceInputService` (`VoiceListenOutcome`, `StubVoiceInputService`, `voiceInputServiceProvider`) hỗ trợ fallback an toàn Android & Web trong `lib/core/platform/voice_input_service.dart` và export tại `lib/core/platform/platform_services.dart`
- [x] T002 [P] Tạo domain models (`AiChatMessageModel`, `NlpTransactionDraft`, `NlpParseResult`, `FinancialContextSnapshot`, `SpendingInsightReport`) và interfaces (`AiChatRepository`, `AiNlpParserService`, `AiChatResponderService`, `AiInsightService`) trong `lib/features/ai_assistant/domain/`
- [x] T003 [P] Tạo `AiJsonExtractor` bóc tách JSON object/array từ văn bản phản hồi (kể cả markdown code fence) trong `lib/features/ai_assistant/data/ai_json_extractor.dart`
- [x] T004 [US1] Triển khai `VietnameseNlpFallbackParser` (tách đa khoản, hiểu `k`/`nghìn`/`ngàn`/`tr`/`triệu`/`củ`/`xị`, ngày tương đối, loại `expense`/`income`/`transfer`, map danh mục & ví bằng `normalizeVietnamese`, clamp số tiền & ngày tương lai) trong `lib/features/ai_assistant/domain/vietnamese_nlp_fallback_parser.dart`
- [x] T005 [US2] [US3] Triển khai `LocalFinancialAdvisor` (trả lời hỏi đáp rule-based và dựng `SpendingInsightReport` định lượng từ `FinancialContextSnapshot`) trong `lib/features/ai_assistant/domain/local_financial_advisor.dart`
- [x] T006 [US2] Triển khai `DriftAiChatRepository` bọc `AiChatMessagesDao` (`watchMessages`, `appendMessage`, `clearHistory`) dùng `UuidGenerator.v4()`, UTC timestamp, `userId` Guest/Auth và `SyncStatus.pending` trong `lib/features/ai_assistant/data/drift_ai_chat_repository.dart`
- [x] T007 [US1] Triển khai `GeminiNlpParserService` gọi `GeminiClient.generateJson` kèm `responseSchema`, sanitize/clamp draft và fallback tự động sang `VietnameseNlpFallbackParser` trong `lib/features/ai_assistant/data/gemini_nlp_parser_service.dart`
- [x] T008 [US2] Triển khai `GeminiChatService` gửi `FinancialContextSnapshot.toPromptText()` + tối đa 10 tin nhắn gần nhất qua `GeminiClient.generateText` và fallback `LocalFinancialAdvisor` trong `lib/features/ai_assistant/data/gemini_chat_service.dart`
- [x] T009 [US3] Triển khai `GeminiInsightService` gọi `GeminiClient.generateJson` trả `SpendingInsightReport` và fallback `LocalFinancialAdvisor` trong `lib/features/ai_assistant/data/gemini_insight_service.dart`
- [x] T010 [P] [US1] Viết unit tests cho `VietnameseNlpFallbackParser` (1 khoản, đa khoản, transfer, đơn vị tiền Việt, ngày tương đối, kẹp ngày tương lai, chuỗi rỗng) và `AiJsonExtractor` trong `test/features/ai_assistant/vietnamese_nlp_fallback_parser_test.dart` và `test/features/ai_assistant/ai_json_extractor_test.dart`
- [x] T011 [P] [US1] [US2] [US3] Viết unit tests cho `GeminiNlpParserService`, `GeminiChatService` (giới hạn 10 tin nhắn lịch sử), `GeminiInsightService` (fake `GeminiClient` + offline/429/timeout/invalid JSON fallback) trong `test/features/ai_assistant/gemini_ai_services_test.dart`
- [x] T012 [P] [US2] Viết unit tests cho `DriftAiChatRepository` với `NativeDatabase.memory()` (insert Guest/Auth, `watchMessages`, `clearHistory` soft delete giữ `syncStatus = pending`) trong `test/features/ai_assistant/drift_ai_chat_repository_test.dart`

**Checkpoint Đợt 2**: `flutter analyze` sạch và toàn bộ unit test của `003` + test cũ đều pass.

---

## Đợt 3 — Providers, UI, Routing, Entry Points, Widget Tests & Converge (`T013`–`T022`)

- [x] T013 Tạo providers & controllers (`financialContextSnapshotProvider`, `aiChatMessagesProvider`, `nlpQuickEntryControllerProvider`, `aiChatControllerProvider`, `aiInsightControllerProvider`) trong `lib/features/ai_assistant/presentation/providers/ai_assistant_providers.dart`
- [x] T014 [P] [US1] Xây dựng UI tab Nhập nhanh NLP (`nlp_quick_entry_tab.dart`, `nlp_draft_card.dart` dùng `TransactionTileVariant.aiDraft`, `nlp_draft_edit_sheet.dart`) hỗ trợ chọn/bỏ chọn, sửa từng draft, lưu hàng loạt và nút `VoiceInputService` trong `lib/features/ai_assistant/presentation/widgets/`
- [x] T015 [P] [US2] Xây dựng UI tab Chatbot AI (`ai_chat_tab.dart`, `ai_chat_bubble.dart`) gồm 4 chip gợi ý, danh sách hội thoại, nút xóa lịch sử có `AppDialog` xác nhận và trạng thái fallback trong `lib/features/ai_assistant/presentation/widgets/`
- [x] T016 [P] [US3] Xây dựng UI tab Phân tích chi tiêu (`ai_insights_tab.dart`) hiển thị tóm tắt cục bộ + báo cáo AI (`highlights`, `warnings`, `recommendations`, `savingPotentialVnd`) + nút làm mới trong `lib/features/ai_assistant/presentation/widgets/`
- [x] T017 [US4] Tạo `AiAssistantScreen` (3 tab `Nhập nhanh` / `Hỏi đáp` / `Phân tích`, hỗ trợ `initialTab`, Light/Dark, Responsive Mobile/Web, cảnh báo khi chưa có ví active) trong `lib/features/ai_assistant/presentation/screens/ai_assistant_screen.dart`
- [x] T018 [US4] Đăng ký route `AppRoutes.aiAssistant` (`/ai-assistant` + `?tab=`) trong `lib/core/router/routes.dart` và `lib/core/router/app_router.dart`
- [x] T019 [US4] Gắn điểm truy cập Trợ lý AI tại `OverviewBalanceCard`/`DashboardScreen` (nút `Nhập AI`), `TransactionsScreen` (nút `Nhập AI`) và `SettingsScreen` (thẻ `Trợ lý AI & Nhập thông minh`)
- [x] T020 [US1] [US2] [US3] [US4] Viết widget tests cho `AiAssistantScreen` (tách đa khoản -> sửa draft -> lưu hàng loạt; chat gửi/nhận/xóa lịch sử; tab phân tích fallback; Mobile & Web, giữ `test/widget_test.dart` xanh) trong `test/features/ai_assistant/ai_assistant_screen_test.dart`
- [x] T021 Chạy kiểm chứng tự động toàn dự án (`flutter analyze`, `flutter test`, `flutter build web`) và cập nhật bảng tiến độ + Nhật ký trong `PROGRESS.md`
- [ ] T022 Thực hiện kiểm thử thủ công đa nền tảng (Chrome Web + Android) theo `specs/003-ai-nlp-assistant/quickstart.md` và hoàn tất tick task cuối trong `PROGRESS.md`

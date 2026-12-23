# Feature Specification: Trợ lý AI NLP & Chatbot Chi tiêu (`003-ai-nlp-assistant`)

**Spec Directory**: `specs/003-ai-nlp-assistant` | **Branch**: `feat/duong-ai-nlp-assistant` | **Created**: `2026-12-23` | **Status**: Clarified & Ready

## Clarifications (Đã chốt)

1. **0 package mới**: Tái sử dụng `GeminiClient` (`lib/core/ai/`) + `http: ^1.7.0`. Nhập giọng nói đóng gói qua abstraction `VoiceInputService` (`lib/core/platform/voice_input_service.dart`) với fallback an toàn hướng dẫn dùng micro bàn phím hệ thống (Gboard/OS dictation) trên Android & Web (không crash, không lỗi Wasm).
2. **Không tự động lưu giao dịch AI**: Mọi khoản thu/chi/chuyển khoản tách từ NLP/Voice hiển thị dạng bản nháp (`TransactionTileVariant.aiDraft`) để người dùng kiểm tra, chỉnh sửa (loại, số tiền, danh mục, ví nguồn/đích, ngày, ghi chú), bỏ chọn từng khoản rồi mới xác nhận lưu hàng loạt với `source = nlp` (hoặc `voice`).
3. **Offline & Fault-Tolerance (Zero-Crash)**: Khi mất mạng, thiếu `GEMINI_API_KEY`, timeout hoặc Gemini lỗi/JSON sai định dạng, hệ thống tự động fallback sang `VietnameseNlpFallbackParser` (regex + từ khóa tiếng Việt) cho NLP và `LocalFinancialAdvisor` (rule-based trên dữ liệu thật) cho Chatbot & Phân tích chi tiêu, kèm thông báo tiếng Việt thân thiện (không lộ raw exception hay API key).
4. **Lịch sử hội thoại & Đồng bộ**: Lưu trực tiếp vào bảng `ai_chat_messages` qua `AiChatMessagesDao` (`role` chỉ `user`/`assistant`, timestamp UTC, `userId = currentUserIdProvider`, `syncStatus = pending`), hoạt động ở cả chế độ Guest (`userId = null`) lẫn Authenticated (tự đồng bộ 2 chiều qua hạ tầng `001`).
5. **Điều hướng không phá 5 tab chuẩn**: Thêm route `/ai-assistant` (hỗ trợ `?tab=nlp|chat|insights`) ngoài `ShellRoute`; gắn điểm truy cập nhanh ở Dashboard (`OverviewBalanceCard`), tab Giao dịch (`TransactionsScreen`) và tab Menu (`SettingsScreen`).

## User Stories & Acceptance Criteria

### US1 (P1 — MVP): Nhập giao dịch nhanh tiếng Việt đa khoản (NLP Quick Entry)
- Người dùng nhập câu tự nhiên tiếng Việt (ví dụ: `"Sáng ăn phở 45k, đổ xăng 80k, chiều nhận lương 12tr vào Techcombank"`), hệ thống tách thành 1 hoặc nhiều giao dịch (`expense`, `income`, `transfer`).
- Hiểu các đơn vị tiền Việt (`k`, `nghìn`, `ngàn`, `tr`, `triệu`, `củ`, `xị`), mốc ngày tương đối (`hôm nay`, `hôm qua`, `dd/MM`, `dd/MM/yyyy`), tự map tên danh mục và ví hiện có (fallback `"Khác"` `00000000-0000-4000-8000-000000000010` / `00000000-0000-4000-8000-000000000011` và ví dùng gần nhất / ví active đầu tiên).
- Chuẩn hóa ràng buộc dữ liệu `011`: `amount` là số nguyên VND `1..999_999_999_999`, kẹp ngày tương lai về thời điểm hiện tại, cắt gọn `note <= 200` ký tự.
- Người dùng rà soát, sửa từng bản nháp, chọn/bỏ chọn khoản muốn lưu, rồi lưu toàn bộ các khoản hợp lệ vào Drift (`TransactionRepository.createTransaction`) và cập nhật số dư ví ngay lập tức.
- Tự động fallback sang `VietnameseNlpFallbackParser` khi offline, thiếu key hoặc Gemini lỗi.

### US2 (P1): Chatbot Trợ lý Tài chính trên dữ liệu thật
- Người dùng đặt câu hỏi tự do hoặc chọn 1 trong 4 chip gợi ý nhanh (ví dụ: tổng chi tháng này, danh mục chi nhiều nhất, tiến độ ngân sách, gợi ý tiết kiệm).
- Hệ thống tổng hợp `FinancialContextSnapshot` ẩn danh tài khoản (tổng tài sản, danh sách ví active, thu/chi tháng này vs tháng trước, top 6 danh mục chi, top 5 khoản chi lớn, tiến độ ngân sách tháng, mục tiêu tiết kiệm; **KHÔNG gửi PII** như email/ID nội bộ) làm ngữ cảnh cho `GeminiChatService`, kèm tối đa **10 tin nhắn gần nhất**.
- Tin nhắn của `user` và `assistant` được lưu bền vững trong `ai_chat_messages`, giữ nguyên khi tải lại màn hình/app và cho phép xóa mềm toàn bộ lịch sử (có hộp thoại xác nhận).
- Khi offline/thiếu key/AI lỗi: tự động phản hồi bằng `LocalFinancialAdvisor` dựa trên dữ liệu thật tại thiết bị.

### US3 (P2): Phân tích Thói quen Chi tiêu (AI Spending Insights)
- Luôn hiển thị ngay các chỉ số tóm tắt cục bộ từ dữ liệu thật (thu/chi tháng hiện tại, chênh lệch so với tháng trước, danh mục chi cao nhất, ngân sách chạm mốc cảnh báo `>= 80%`) kể cả khi offline.
- Người dùng bấm phân tích sâu để nhận báo cáo có cấu trúc (`headline`, `highlights`, `warnings`, `recommendations`, `savingPotentialVnd`) từ `GeminiInsightService`, cache kết quả theo phiên để tránh gọi lặp tốn token, có nút **Làm mới**.
- Tự động fallback sang báo cáo từ `LocalFinancialAdvisor` nếu không gọi được Gemini.

### US4 (P2): Hỗ trợ Giọng nói an toàn đa nền tảng & Tích hợp UI
- Nút micro trên tab Nhập nhanh gọi qua `VoiceInputService`; trên nền tảng chưa có SDK nhận diện giọng nói trực tiếp (Android/Web khi chưa bật voice native), hiển thị hướng dẫn dùng nút micro trên bàn phím hệ thống (Gboard/OS dictation) hoặc gõ trực tiếp — tuyệt đối không văng exception.
- Đảm bảo 100% Light/Dark mode, `Theme`/`AppSemanticColors`/`AppSpacing`/`Shared Widgets`, responsive Mobile 1 cột (`< 600dp`) và Tablet/Web (`>= 600dp`, `maxWidth = 1120dp`), vùng chạm `>= 48dp`.

## Edge Cases & Constraints

- **Chưa có ví active**: Tab Nhập nhanh hiển thị `AppEmptyState` hướng dẫn tạo ví kèm nút điều hướng thẳng tới `/wallets/new`.
- **Câu rỗng hoặc không chứa số tiền hợp lệ**: Không tạo bản nháp lỗi; hiển thị thông báo tiếng Việt thân thiện kèm ví dụ mẫu.
- **Giao dịch chuyển khoản (`transfer`)**: Cần ít nhất 2 ví active khác nhau (`toWalletId != walletId`); nếu thiếu ví đích hoặc trùng ví nguồn thì đánh dấu cảnh báo ngay trên draft card và chặn lưu khoản đó cho đến khi người dùng chỉnh hợp lệ.
- **Bảo mật & Schema**: Không đổi `AppDatabase.schemaVersion = 1`; không sửa `lib/core/ai/gemini_client.dart`, `lib/core/config/app_config.dart`, `lib/core/database/daos/ai_chat_messages_dao.dart`; không thêm package vào `pubspec.yaml`; không lộ API key hoặc raw exception/stack trace.

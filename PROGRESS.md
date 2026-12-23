# Theo dõi Tiến độ Dự án SpendWise

## Ghi chú bàn giao (23/12/2026)
- Đã xong: nền móng, 010 (đã merge), 011 (code xong, CHƯA test tay, CHƯA converge).
- Chưa làm: 020, 021, 022, 012 (Kiên làm 020-022; 012, 001, 002, 003 cần phân người).
- Việc đầu tiên của Kiên: test tay 011 theo specs/011-transactions-search-filter/quickstart.md, tick task thủ công, rồi bắt đầu 020.
- Package đã duyệt: image_picker, path_provider (011); fl_chart (020, dự kiến).
- Lưu ý: nhánh main và dev từng lệch nhau, luôn kéo dev mới trước khi tách nhánh.

## 1. Tổng quan

- **Tên ứng dụng**: SpendWise — Ứng dụng Quản lý chi tiêu thông minh tích hợp AI
- **Tech stack**: Flutter (Dart `^3.14.0`), Material 3, Riverpod (`flutter_riverpod`), `go_router`, Drift (SQLite + WASM/Web), Supabase (PostgreSQL + RLS), Gemini API, `google_fonts` (`Be Vietnam Pro`), `intl` (`vi_VN`), `equatable`
- **Ngày cập nhật gần nhất**: `2026-12-23`
- **Nhánh đang làm**: `feat/duong-ai-nlp-assistant` (tách từ `dev` tại `c79daf5`)
- **Tài liệu chuẩn**: [constitution.md](.specify/memory/constitution.md) · [MASTER.md](design-system/spendwise/MASTER.md) · [db-schema.md](docs/db-schema.md)

---

## 2. Bảng Module

| ID / Module | Tên tính năng | Phụ trách | Specify | Clarify | Plan | Tasks | Analyze | Implement | Converge | Trạng thái | Tiến độ task | Nhánh git | Ghi chú |
| --- | --- | --- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | --- | --- | --- | --- |
| Foundation | Nền móng (constitution, MASTER.md, Theme, Shared Widgets, DB schema, platform fallback, CI) | Nhóm (Dương) | — | — | — | — | — | ✅ | — | Đã merge vào `dev` | — | `feat/duong-foundation` | Đã merge PR #1 vào `dev` (`6dd412f`) và PR #2 vào `main` (`7200adf`) |
| `010-wallets-categories` | Quản lý Đa ví và Danh mục Thu/Chi | Hiếu | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | Đã merge vào `main` | **43/43 (100%)** | `feat/hieu-wallets-categories` | Đã tick `T043` (`61257ed`); PR #3 & #4 đã merge vào `origin/main` (`2367585`). Cần đồng bộ lại vào `dev` local |
| `011-transactions-search-filter` | Quản lý Giao dịch Thu/Chi/Chuyển khoản & Tìm kiếm, Lọc | Hiếu | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | Hoàn tất (sẵn sàng mở PR) | **44/44 (100%)** | `feat/hieu-transactions-search-filter` | Converged & đã pass kiểm thử thủ công `T044`. `flutter analyze` sạch, `flutter test` 68/68 pass, `flutter build web` OK |
| `020-dashboard-analytics` | Dashboard & Biểu đồ phân tích | Kiên | ✅ | ✅ | ✅ | ✅ | — | ✅ | ⬜ | Chờ kiểm thử thủ công (`T034`) | **33/34 (97%)** | `feat/kien-dashboard-analytics` | `flutter analyze` sạch, `flutter test` 88/88 pass, `flutter build web` OK |
| `021-budgets-saving-goals` | Ngân sách & Mục tiêu tiết kiệm | Kiên | ✅ | ✅ | ✅ | ✅ | — | ✅ | ⬜ | Chờ kiểm thử thủ công (`T027`) | **26/27 (96%)** | `feat/kien-dashboard-analytics` | `flutter analyze` sạch, `flutter test` 92/92 pass |
| `012-recurring-offline-security` | Giao dịch định kỳ, Nhắc nhở & Khóa PIN/Sinh trắc học | Hiếu | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | Chưa bắt đầu | 0/0 (0%) | — | Dùng `BiometricService` & `NotificationService` abstraction |
| `022-splitbill-export-settings` | Chia tiền nhóm, Xuất file & Cài đặt nâng cao | Kiên | ✅ | ✅ | ✅ | ✅ | — | ✅ | ⬜ | Chờ kiểm thử thủ công (`T012`) | **11/12 (92%)** | `feat/kien-dashboard-analytics` | `flutter analyze` sạch, `flutter test` 95/95 pass; không thêm package mới |
| `001-auth-cloud-sync` | Xác thực Supabase & Đồng bộ đám mây | Dương | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⬜ | Đã pass E2E live Web + Supabase Cloud (còn một phần `T062`: Android/Google/Offline) | **61/62 (98%)** | `feat/duong-auth-sync` | `flutter analyze` sạch, `flutter test` 112/112 pass, `flutter build web` & `apk --debug` OK; đã pass live Web ↔ Supabase Cloud (US1/US2/US4/US5 Realtime/US6); còn Android APK, Google OAuth (chưa bật provider) & offline emulation |
| `002-ai-receipt-ocr` | Quét hóa đơn OCR bằng Gemini AI | Dương | — | — | — | — | — | — | — | Đã hủy (bỏ khỏi scope) | — | — | Đã gỡ feature OCR; giữ lại hạ tầng `GeminiClient` (`lib/core/ai/`) + `http: ^1.7.0` cho `003` |
| `003-ai-nlp-assistant` | Trợ lý AI NLP & Chatbot chi tiêu | Dương | ✅ | ✅ | ✅ | ✅ | ⬜ | ✅ | ⬜ | Chờ kiểm thử thủ công (`T022`) | **21/22 (95%)** | `feat/duong-ai-nlp-assistant` | Giữ 0 package mới & `schemaVersion = 1`; đã xong Đợt 3 (`T013`–`T021`: providers, UI 3 tab, `/ai-assistant`, entry points, widget tests); `flutter analyze` sạch, `flutter test` 177/177 pass, `flutter build web` OK (Wasm dry run OK); còn `T022` |

---

## 3. Chi tiết Task theo Module

<details>
<summary><strong>010-wallets-categories — 43/43 task (100%) — Đã hoàn tất & merge</strong></summary>

*(Đọc từ nhánh `feat/hieu-wallets-categories:specs/010-wallets-categories/tasks.md`)*

- Phase 1: Setup & Bổ sung DAO (Foundational): **5/5**
- Phase 2: Shared Widgets — IconPicker & ColorPicker: **5/5**
- Phase 3: User Story 1 — Quản lý Ví & Tổng tài sản (P1, MVP): **11/11**
- Phase 4: User Story 3 — Lưu trữ, Khôi phục, Xóa mềm & Kéo thả Ví (P2): **5/5**
- Phase 5: User Story 2 — Quản lý Danh mục Thu/Chi (P1): **10/10**
- Phase 6: Route & Điểm truy cập từ tab Cài đặt (US4): **3/3**
- Phase 7: Polish, Docs & Kiểm chứng cuối: **4/4**

**Task kiểm thử thủ công**: Không còn task chờ (`T043` đã được tick `[x]` trong commit `61257ed`).

</details>

<details>
<summary><strong>011-transactions-search-filter — 44/44 task (100%) — Hoàn tất & sẵn sàng mở PR</strong></summary>

*(Đọc từ `specs/011-transactions-search-filter/tasks.md`)*

- Phase 1: Setup, Package, Helper & Bổ sung DAO (Foundational): **9/9**
- Phase 2: User Story 1 — Domain, Repository & Providers cho Giao dịch Chi/Thu (P1, MVP): **9/9**
- Phase 3: Màn nhập và sửa giao dịch Chi/Thu (US1 — P1): **3/3**
- Phase 4: User Story 2 — Chuyển khoản nội bộ (P1): **3/3**
- Phase 5: User Story 3 — Danh sách nhóm theo ngày, Phân trang, Chi tiết & Xóa (P2): **4/4**
- Phase 6: Ảnh đính kèm với `CameraService` thật & Fallback Web (US3): **5/5**
- Phase 7: User Story 4 — Tìm kiếm không dấu & Bộ lọc đa điều kiện (P2): **5/5**
- Phase 8: Providers tổng hợp trong `contracts/` cho Dashboard (`020`, `021`, `022`): **3/3**
- Phase 9: Polish & Kiểm chứng cuối: **3/3**

**Task kiểm thử thủ công**: Không còn task chờ (`T044` đã xác nhận thành công).

</details>

<details>
<summary><strong>001-auth-cloud-sync — 61/62 task (98%) — Hoàn tất code, test tự động &amp; live E2E Web/Cloud (còn một phần T062)</strong></summary>

*(Đọc từ `specs/001-auth-cloud-sync/tasks.md`)*

- Phase 1: Setup (`supabase_flutter`, `connectivity_plus`, migration Realtime, deep link Android, `RetryPolicy`): **5/5**
- Phase 2: Foundational (`NetworkStatusService`, `SupabaseGateway`, `ProfilesDao`, `SyncDao`, `SyncTableMapper`, domain models, `AuthErrorMapper`, `routes`, `main.dart`): **14/14**
- Phase 3: User Story 1 — Chế độ Guest & Router Guard (MVP): **8/8**
- Phase 4: User Story 2 — Đăng ký / Đăng nhập Email/Password, Xác minh & Quên mật khẩu: **11/11**
- Phase 5: User Story 3 — Google OAuth PKCE & Lifecycle Cancel Guard: **4/4**
- Phase 6: User Story 4 — Nâng cấp Guest & Tích hợp tương thích ngược `010`/`011`: **5/5**
- Phase 7: User Story 5 — Đồng bộ 2 chiều 11 bảng, Pull-First LWW & Realtime: **6/6**
- Phase 8: User Story 6 — Quản lý Hồ sơ & Đăng xuất an toàn 3 lựa chọn: **5/5**
- Phase 9: Polish & Kiểm chứng tự động (`T059`–`T061`; còn `T062` kiểm thử thủ công E2E với `.env` Supabase): **3/4**

**Task kiểm thử thủ công**: Giữ mở `T062` — đã pass live Web + Supabase Cloud (`US1`, `US2` Email Sign-Up/In, `US4` nâng cấp Guest & hợp nhất 0 trùng danh mục, `US5` Realtime Web ↔ Cloud `< 5s`, `US6` đổi tên + đăng xuất sạch + cách ly A↔B, Light/Dark & Responsive; 0 console errors); chưa test live `US3` Google OAuth (chưa bật provider), Quên mật khẩu mail thật, Android APK cross-device (không có thiết bị/emulator), và offline emulation.

</details>

---

## 4. Việc cần làm tiếp (Ưu tiên)

1. **Đồng bộ nhánh `010` về `dev` và rebase/merge vào `feat/hieu-transactions-search-filter`** để có code ví/danh mục (`walletsProvider`, `categoriesProvider`, `allWalletsMapProvider`, `allCategoriesMapProvider`) trước khi chạy `/speckit-implement` cho `011`.
2. **Chạy `/speckit-implement` cho `specs/011-transactions-search-filter`** (`T001`–`T043`, thêm đúng 2 package đã duyệt `image_picker`, `path_provider`).
3. **Kiểm thử thủ công `T044` của `011`** trên Chrome & Android emulator, chạy `/speckit-converge`, cập nhật lại `PROGRESS.md` rồi mở PR vào `dev`.
4. **Khởi động `020-dashboard-analytics` (Kiên)** và **`001-auth-cloud-sync` (Dương)** song song ngay sau khi `011` cung cấp xong `contracts/` báo cáo.

---

## 5. Vấn đề và Quyết định

| Ngày | Hạng mục | Quyết định / Vấn đề đang mở | Trạng thái |
| --- | --- | --- | --- |
| `2026-12-20` | Constitution & Design System | Ban hành Hiến pháp `v1.0.0` và `design-system/spendwise/MASTER.md` (`Be Vietnam Pro`, Material 3, Light/Dark, WCAG AA) | Đã chốt |
| `2026-12-20` | DB Schema (`docs/db-schema.md`) | Drift `schemaVersion = 1` (SQLite/WASM Web), khóa chính UUID v4, số tiền VND nguyên, soft delete, số dư tính động từ `initial_balance + transactions` | Đã chốt |
| `2026-12-23` | `010` Seed danh mục mặc định | Bổ sung danh mục thứ 11 `"Khác"` loại `income` (`00000000-0000-4000-8000-000000000011`) — cả Chi và Thu đều có `"Khác"` không thể ẩn/xóa/đổi loại | Đã chốt |
| `2026-12-23` | `010` Quy tắc Ví & Danh mục | Tối đa `20` ví active; tên ví `1–30` ký tự, tên danh mục `1–24` ký tự; `initial_balance >= 0` (trống = `0 ₫`); số dư hiện tại cho âm (màu `danger`); khóa đổi loại ví/danh mục khi có tx | Đã chốt |
| `2026-12-23` | `011` Packages đã duyệt | Team Lead duyệt thêm đúng 2 package: `image_picker`, `path_provider` (chưa cài vào `pubspec.yaml`, sẽ chạy ở `T001` khi implement `011`) | Đã duyệt |
| `2026-12-23` | `011` Quy tắc Giao dịch & Ảnh | VND `1..999_999_999_999`; không chọn ngày tương lai; ghi chú `<= 200` ký tự; khóa loại khi sửa; phân trang `30`/trang; debounce `300ms`; không lưu bộ lọc; ảnh nén `1280px`/`quality 80` (Android lưu file, Web lưu data URI `<= 1.5 MB`); không đổi `schemaVersion` | Đã chốt |
| `2026-12-23` | **Vấn đề mở**: Đồng bộ nhánh git | Nhánh `feat/hieu-transactions-search-filter` và `dev` local chưa chứa merge của `010-wallets-categories` (hiện đang ở `origin/main` commit `2367585`) | Cần xử lý |
| `2026-12-23` | `002` → `003` Phạm vi AI | Gỡ bỏ module `002-ai-receipt-ocr`, giữ nguyên hạ tầng `GeminiClient` (`lib/core/ai/`), `AppConfig.geminiModel` & `http: ^1.7.0`, chuyển nhánh `feat/duong-ai-nlp-assistant` chuẩn bị cho `003-ai-nlp-assistant` | Đã chốt |

---

## 6. Checklist Bảo vệ (CLO)

| CLO | Hạng mục hồ sơ | Trạng thái | Ghi chú |
| --- | --- | --- | --- |
| **CLO1** | Báo cáo đồ án (kiến trúc, phân tích thiết kế, DB schema, Spec Kit) | Chưa làm | — |
| **CLO2** | Slide thuyết trình | Chưa làm | — |
| **CLO3** | Video demo backup (Android + Web) | Chưa làm | — |
| **CLO4** | Bằng chứng commit/PR/Trello & bảng testcase Android + Web | Chưa làm | — |

---

## 7. Nhật ký

| Ngày | Việc đã làm | Commit / PR liên quan |
| --- | --- | --- |
| `2026-12-20` | Khởi tạo dự án Flutter + cấu trúc Spec Kit | `85d999f` |
| `2026-12-20` | Hoàn thành nền móng: constitution v1.0.0, MASTER.md, Theme, Shared Widgets, DB schema, platform abstractions, CI/PR template | `f1dbce2`, `5aff8ee` |
| `2026-12-20` | Merge PR #1 (`feat/duong-foundation`) vào `dev` và PR #2 (`dev`) vào `main` | `6dd412f` (PR #1), `7200adf` (PR #2) |
| `2026-12-23` | Hoàn thành đặc tả, kế hoạch, implement & test module `010-wallets-categories` (43/43 task) | `4f0541a`, `61257ed` |
| `2026-12-23` | Merge `feat/hieu-wallets-categories` qua PR #3 và PR #4 lên `origin/main` | `22445f7` (PR #3), `2367585` (PR #4) |
| `2026-12-23` | Hoàn thành Specify, Clarify (5/5), Plan, Contracts & Tasks (44 task) cho `011-transactions-search-filter`; tạo `PROGRESS.md` | Chưa commit (`feat/hieu-transactions-search-filter`) |
| `2026-12-23` | Chạy `/speckit-analyze` và sửa 8 điểm tài liệu (`I1, G1, C1, I2, G2, O1, L1, L2`) trong `specs/011-transactions-search-filter/` (tổng số vẫn 44 task) | Chưa commit (`feat/hieu-transactions-search-filter`) |
| `2026-12-23` | Hoàn thành `/speckit-implement` lượt 1/2 cho `011-transactions-search-filter` (Phase 1–5, `T001`–`T028`, 28/44 task; `flutter analyze` sạch lỗi, `flutter test` 58/58 pass) | Chưa commit (`feat/hieu-transactions-search-filter`) |
| `2026-12-23` | Hoàn thành `/speckit-converge` cho `011-transactions-search-filter`: triển khai nốt Phase 6–9 (`T029`–`T043`, 43/44 task, còn kiểm thử thủ công `T044`); `flutter analyze` sạch, `flutter test` 68/68 pass, `flutter build web` thành công (Wasm dry run OK) | Chưa commit (`feat/hieu-transactions-search-filter`) |
| `2026-12-23` | Xác nhận kiểm thử thủ công `T044` thành công — hoàn tất `011-transactions-search-filter` (**44/44 task — 100%**) | Chưa commit (`feat/hieu-transactions-search-filter`) |
| `2026-12-23` | Hoàn thành Specify, Clarify (5/5 tự chọn), Plan, Research, Data Model, Contracts, Quickstart & Tasks (**34 task**) cho `020-dashboard-analytics` | Chưa commit (`feat/kien-dashboard-analytics`) |
| `2026-12-23` | Implement `020-dashboard-analytics` (`T001`–`T033`, **33/34 task**): cài `fl_chart`, mở rộng nhẹ `011` (`categoryIncomeTotalsProvider`), 3 chart widgets dùng chung, `DashboardScreen` & `AnalyticsScreen`, gắn routes `/` & `/statistics`, sửa lỗi cursor assertion ở `AppAmountField`; `flutter analyze` sạch, `flutter test` 88/88 pass, `flutter build web` OK | Chưa commit (`feat/kien-dashboard-analytics`) |
| `2026-12-23` | Hoàn thành Specify, Clarify (5/5 tự chọn), Plan, Research, Data Model, Contracts, Quickstart & Tasks (**27 task**) cho `021-budgets-saving-goals` | Chưa commit (`feat/kien-dashboard-analytics`) |
| `2026-12-23` | Implement `021-budgets-saving-goals` (`T001`–`T026`, **26/27 task**): mở rộng `BudgetsDao`/`GoalsDao`, `lib/features/budgets/` & `lib/features/goals/`, gắn routes `/budgets` & `/goals/:id`; `flutter analyze` sạch, `flutter test` 92/92 pass | Chưa commit (`feat/kien-dashboard-analytics`) |
| `2026-12-23` | Hoàn thành Spec Kit & implement `022-splitbill-export-settings` (`T001`–`T011`, **11/12 task**): Split Bills (`/split-bills`, `/split-bills/:id`), CSV Export UTF-8 BOM (`/export`, IO `path_provider` / Web clipboard fallback), gắn vào `SettingsScreen`; `flutter analyze` sạch, `flutter test` 95/95 pass | Chưa commit (`feat/kien-dashboard-analytics`) |
| `2026-12-23` | Triển khai `001-auth-cloud-sync` (`T001`–`T061`, 61/62 task; thêm `supabase_flutter` + `connectivity_plus`, giữ `schemaVersion = 1` & `20261220000001_initial_schema.sql`): `flutter analyze` sạch, `flutter test` 112/112 pass, `flutter build web` & `apk --debug` OK; đã pass live E2E Web ↔ Supabase Cloud (`US1`/`US2`/`US4`/`US5` Realtime/`US6`, 0 console errors); giữ mở `T062` cho phần chưa test live (Android APK, Google OAuth, Quên mật khẩu, offline emulation) | `feat/duong-auth-sync` |
| `2026-12-23` | Gỡ `002-ai-receipt-ocr`, giữ nguyên hạ tầng `GeminiClient` (`lib/core/ai/`), `AppConfig.geminiModel` & `http: ^1.7.0` và chuẩn bị nhánh `feat/duong-ai-nlp-assistant` cho `003-ai-nlp-assistant`: `flutter analyze` sạch, `flutter test` 119/119 pass, `flutter build web` OK (Wasm dry run OK) | `feat/duong-ai-nlp-assistant` |
| `2026-12-23` | Hoàn thành Specify, Clarify, Plan, Quickstart & Tasks (**22 task**) cho `003-ai-nlp-assistant` (chia 3 đợt triển khai gọn context) | `feat/duong-ai-nlp-assistant` |
| `2026-12-23` | Hoàn thành Đợt 2 `003-ai-nlp-assistant` (`T001`–`T012`, **12/22 task**): `VoiceInputService`, domain models/interfaces, `AiJsonExtractor`, `VietnameseNlpFallbackParser`, `LocalFinancialAdvisor`, `DriftAiChatRepository`, `GeminiNlpParserService`, `GeminiChatService`, `GeminiInsightService` & unit tests; `flutter analyze` sạch, `flutter test` 172/172 pass | `feat/duong-ai-nlp-assistant` |
| `2026-12-23` | Hoàn thành Đợt 3 `003-ai-nlp-assistant` (`T013`–`T021`, **21/22 task**, còn `T022` kiểm thử thủ công): `ai_assistant_providers.dart`, UI 3 tab (`NlpQuickEntryTab`, `AiChatTab`, `AiInsightsTab`), `AiAssistantScreen`, route `/ai-assistant`, entry points (Dashboard/Giao dịch/Cài đặt) & widget tests (`ai_assistant_screen_test.dart`); `flutter analyze` sạch, `flutter test` 177/177 pass, `flutter build web` OK (Wasm dry run OK) | `feat/duong-ai-nlp-assistant` |

---

## 8. Quy tắc Bảo trì

- Sau mỗi `/speckit-implement`, `/speckit-converge`, merge PR hoặc khi tick task kiểm thử thủ công, cập nhật dòng module tương ứng, số task, và thêm một dòng vào **Nhật ký**.
- Không sửa số liệu bằng tay không có căn cứ; luôn đếm lại trực tiếp từ `specs/*/tasks.md` và `git log`.
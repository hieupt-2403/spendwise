---

description: "Task list for feature 011-transactions-search-filter (Quản lý Giao dịch Thu/Chi/Chuyển khoản & Tìm kiếm, Lọc)"
---

# Tasks: Quản lý Giao dịch Thu / Chi / Chuyển khoản và Tìm kiếm, Lọc

**Input**: Design documents from `specs/011-transactions-search-filter/` (`spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/transactions_contracts.md`, `quickstart.md`)

**Prerequisites**:
- Đã merge nhánh `010-wallets-categories` (`feat/hieu-wallets-categories`) vào nhánh hiện tại trước khi chạy `/speckit-implement`.
- Chỉ được phép thêm 2 package đã được Team Lead duyệt: **`image_picker`**, **`path_provider`**.

**Format**: `[ID] [P?] [Story] Description`
- **[P]**: Có thể làm song song (khác file, không phụ thuộc task chưa xong).
- **[Story]**: Gắn nhãn user story (`[US1]`, `[US2]`, `[US3]`, `[US4]`, `[US5]`).

---

## Phase 1: Setup, Package, Helper & Bổ sung DAO (Foundational)

**Purpose**: Cài đặt 2 package đã duyệt, viết helper chuẩn hóa tiếng Việt không dấu, mở rộng `TransactionsDao` và tạo 3 Shared Widgets mới dùng chung cho `011` và `020/021/022` (không đổi `schemaVersion = 1`).

- [ ] T001 Chạy `flutter pub add image_picker path_provider` (CHỈ 2 package đã được Team Lead duyệt; không thêm package nào khác)
- [ ] T002 [P] Tạo `lib/core/utils/vietnamese_text_normalizer.dart` với hàm thuần `normalizeVietnamese(String input)` (lowercase, `đ`/`Đ` → `d`, bỏ toàn bộ dấu tiếng Việt, gom khoảng trắng thừa)
- [ ] T003 [P] Viết unit test cho `normalizeVietnamese` (có dấu/không dấu, `đ`/`Đ`, chữ hoa/thường, khoảng trắng thừa, chuỗi rỗng) trong `test/core/utils/vietnamese_text_normalizer_test.dart`
- [ ] T004 [P] Bổ sung vào `lib/core/database/daos/transactions_dao.dart` các hàm truy vấn lọc SQL (`getFilteredPage`, `getFilteredAll`, `watchFiltered`, `watchById`, `watchByDateRange`, `countFiltered`, `computeSummaryFiltered`, sắp xếp theo `(occurredAt DESC, id DESC)`)
- [ ] T005 Chạy `dart run build_runner build --delete-conflicting-outputs` để sinh lại `transactions_dao.g.dart` (phụ thuộc T004)
- [ ] T006 [P] Tạo `lib/shared/widgets/amount_quick_add_bar.dart` (các nút cộng dồn `+10.000`, `+50.000`, `+100.000`, `+500.000`, vùng chạm `>= 48dp`, dùng token `MASTER.md`)
- [ ] T007 [P] Tạo `lib/shared/widgets/filter_chip_bar.dart` (hiển thị chip bộ lọc đang áp dụng có nút gỡ từng cái + nút `Xóa tất cả`)
- [ ] T008 [P] Tạo `lib/shared/widgets/entity_picker_bottom_sheet.dart` (bottom sheet chọn 1 hoặc nhiều mục cho ví/danh mục, tái sử dụng ở `011` và `021`)
- [ ] T009 Export `amount_quick_add_bar.dart`, `filter_chip_bar.dart`, `entity_picker_bottom_sheet.dart` trong `lib/shared/widgets/widgets.dart` (phụ thuộc T006–T008)

**Checkpoint**: Nền tảng helper, DAO, package và shared widgets đã sẵn sàng.

---

## Phase 2: User Story 1 — Domain, Repository & Providers cho Giao dịch Chi/Thu (Priority: P1) 🎯 MVP

**Goal**: Xây dựng mô hình domain, hàm tổng hợp thuần, repository Drift (lưu UTC, transaction ACID, lưu ví/danh mục dùng gần nhất vào `app_settings`) và Riverpod providers cho CRUD giao dịch Chi/Thu.

**Independent Test**: Unit test `DriftTransactionRepository` bằng `NativeDatabase.memory()` xác nhận tạo/sửa/xóa mềm Chi/Thu làm số dư ví & tổng tài sản (`010`) cập nhật chính xác, chặn `<= 0`, chặn ngày tương lai, chặn ghi chú `> 200` ký tự, khóa loại khi sửa.

### Tests cho User Story 1

- [ ] T010 [P] [US1] Viết unit test hàm thuần `transaction_aggregator.dart` (nhóm theo ngày local kể cả `00:05`/`23:55`, tổng thu/chi loại trừ chuyển khoản, category totals, cashflow buckets ngày/tuần/tháng, top N khoản chi) trong `test/features/transactions/transaction_aggregator_test.dart`
- [ ] T011 [P] [US1] Viết unit test `DriftTransactionRepository` với `NativeDatabase.memory()` (thêm chi/thu, sửa số tiền & đổi ví, sửa giao dịch cũ thuộc ví hoặc danh mục đã lưu trữ mà vẫn giữ nguyên các trường đó khi chỉ đổi số tiền/ghi chú, xóa mềm hoàn lại số dư ví, chặn `amount <= 0` / `> 999_999_999_999`, chặn ngày tương lai, chặn ghi chú `> 200` ký tự, khóa đổi loại khi sửa, lưu/đọc ví & danh mục gần nhất từ `app_settings`) trong `test/features/transactions/drift_transaction_repository_test.dart`

### Implementation cho User Story 1

- [ ] T012 [P] [US1] Tạo `TransactionType`, `TransactionSource`, `TransactionModel`, `LastUsedSelection`, `TransactionConstraints` (`minAmount = 1`, `maxAmount = 999_999_999_999`, `maxNoteLength = 200`, `defaultPageSize = 30`, `searchDebounce = 300ms`, `quickAmountIncrements`) trong `lib/features/transactions/domain/transaction_model.dart`
- [ ] T013 [P] [US1] Tạo `DateRangePreset`, `TransactionFilter`, `TransactionSummary`, `TransactionDayGroup`, `TransactionPageResult`, `TransactionPageState`, `CategoryExpenseTotal`, `CashFlowBucket`, `TimeGranularity` trong `lib/features/transactions/domain/transaction_filter.dart`
- [ ] T014 [P] [US1] Tạo các hàm thuần nhóm ngày, tính summary, `aggregateExpenseByCategory`, `aggregateCashFlowBuckets`, `resolveDatePresetBounds` trong `lib/features/transactions/domain/transaction_aggregator.dart` (phụ thuộc T012, T013)
- [ ] T015 [P] [US1] Tạo interface `TransactionRepository` (đủ cả CRUD + Reporting APIs theo `contracts/transactions_contracts.md`) trong `lib/features/transactions/domain/transaction_repository.dart` (phụ thuộc T012, T013)
- [ ] T016 [P] [US1] Tạo `transaction_mapper.dart` ánh xạ Drift `Transaction` ↔ `TransactionModel` (chuyển UTC khi lưu) trong `lib/features/transactions/data/transaction_mapper.dart` (phụ thuộc T012)
- [ ] T017 [US1] Triển khai `DriftTransactionRepository` (phần CRUD Chi/Thu, validation đầy đủ, `_db.transaction(...)`, lưu/đọc `app_settings`, trả `Result<T>`; khi soft delete **giữ nguyên** `attachmentPath`/file ảnh để bảo toàn đồng bộ & khôi phục ở module `001`) trong `lib/features/transactions/data/drift_transaction_repository.dart` (phụ thuộc T002, T005, T012–T016)
- [ ] T018 [US1] Tạo `transactionRepositoryProvider`, `transactionFilterProvider`, `transactionsProvider`, `pagedTransactionsProvider`, `groupedTransactionsProvider`, `transactionByIdProvider`, `transactionControllerProvider` trong `lib/features/transactions/presentation/providers/transaction_providers.dart` (phụ thuộc T017)

**Checkpoint**: Tầng nghiệp vụ Chi/Thu hoàn tất và số dư ví `010` tự động phản ứng qua Drift stream.

---

## Phase 3: Màn nhập và sửa giao dịch Chi/Thu (US1 — P1)

**Goal**: Màn hình `TransactionFormScreen` tạo/sửa giao dịch với `AppAmountField`, `AmountQuickAddBar`, chọn ví/danh mục (ẩn mục đã lưu trữ khi tạo mới, giữ nguyên mục cũ khi sửa), chọn ngày giờ (chặn tương lai quá hôm nay), ghi chú `<= 200` ký tự, loading/error state.

- [ ] T019 [US1] Tạo `TransactionFormScreen` hỗ trợ tạo mới & sửa Chi/Thu (dùng `AppAmountField`, `AmountQuickAddBar`, `EntityPickerBottomSheet`, `showDatePicker`/`showTimePicker` chặn ngày tương lai, tự chọn ví/danh mục gần nhất hoặc fallback ví đầu tiên + `"Khác"`, khóa loại khi sửa, thông báo lỗi tiếng Việt thân thiện, loading/empty/error state) trong `lib/features/transactions/presentation/screens/transaction_form_screen.dart` (phụ thuộc T006, T008, T018)
- [ ] T020 [US1] Xử lý trạng thái người dùng chưa có ví active nào trong `TransactionFormScreen` (`AppEmptyState` kèm nút chuyển nhanh sang `/wallets/new`)
- [ ] T021 [P] [US1] Viết widget test cho `TransactionFormScreen` (validation `0`/âm/trống, bấm nút gợi ý `+50.000` hai lần = `100.000 ₫`, ví/danh mục đã lưu trữ không có trong picker tạo mới, khóa loại khi sửa) trong `test/features/transactions/transaction_form_screen_test.dart` (phụ thuộc T019)

**Checkpoint**: Có thể tạo và sửa giao dịch Chi/Thu nhanh qua UI chuẩn `MASTER.md`.

---

## Phase 4: User Story 2 — Chuyển khoản nội bộ (Priority: P1)

**Goal**: Cho phép tạo, sửa và xóa mềm giao dịch chuyển khoản giữa hai ví khác nhau đều đang hoạt động, không có danh mục, không tính vào thu/chi, cho phép ví nguồn xuống số dư âm (cảnh báo màu `danger`), tổng tài sản không đổi.

- [ ] T022 [US2] Hoàn thiện nhánh `transfer` trong `DriftTransactionRepository` (`wallet_id != to_wallet_id`, `categoryId = null`, cả hai ví active khi tạo mới, cho phép ví nguồn âm, xóa mềm hoàn lại cả 2 phía) trong `lib/features/transactions/data/drift_transaction_repository.dart`
- [ ] T023 [US2] Mở rộng `TransactionFormScreen` (`lib/features/transactions/presentation/screens/transaction_form_screen.dart`) hỗ trợ tab **Chuyển khoản** (chọn Ví nguồn & Ví đích, ẩn ô Danh mục, chặn chọn cùng 1 ví kèm lỗi rõ ràng, hiển thị cảnh báo màu `danger` nếu số dư ví nguồn sau chuyển khoản `< 0`)
- [ ] T024 [P] [US2] Bổ sung unit test chuyển khoản nội bộ (2 ví khác nhau, chặn cùng 1 ví, không tính thu/chi, tổng tài sản không đổi, xóa chuyển khoản hoàn lại cả 2 ví, ví nguồn âm) vào `test/features/transactions/drift_transaction_repository_test.dart`

**Checkpoint**: Đủ 3 loại giao dịch (`Chi`, `Thu`, `Chuyển khoản`) hoạt động chính xác với số dư ví.

---

## Phase 5: User Story 3 — Danh sách nhóm theo ngày, Phân trang, Chi tiết & Xóa (Priority: P2)

**Goal**: Tab Giao dịch nhóm theo ngày (mới nhất trước) kèm tổng Thu/Chi ngày (không tính chuyển khoản), tải theo trang `30` mục/lần, xem màn hình Chi tiết giao dịch kèm nút Sửa & Xóa (có xác nhận `AppDialog`).

- [ ] T025 [P] [US3] Tạo `TransactionDayHeader` (hiển thị ngày địa phương `Hôm nay`/`Hôm qua`/`dd/MM/yyyy` + tổng Thu `+... ₫` và tổng Chi `-... ₫` dùng `tabular figures`) trong `lib/features/transactions/presentation/widgets/transaction_day_header.dart`
- [ ] T026 [US3] Tạo `TransactionsScreen` (dùng `TransactionTile`, `TransactionDayHeader`, `ScrollController` gọi `loadMore()` khi gần cuối danh sách, đủ trạng thái `AppLoading`, `AppEmptyState` `"Chưa có giao dịch"`, `AppErrorView` kèm nút Thử lại) trong `lib/features/transactions/presentation/screens/transactions_screen.dart` (phụ thuộc T018, T025)
- [ ] T027 [US3] Tạo `TransactionDetailScreen` (hiển thị đầy đủ số tiền, loại, ví nguồn/đích, danh mục kể cả đã lưu trữ, ngày giờ theo múi giờ local, ghi chú đầy đủ, nguồn nhập, nút Sửa và Xóa có `AppDialog` xác nhận + `AppLoading`/`AppErrorView`/`AppEmptyState`; khi soft delete giữ nguyên file ảnh để không mất dữ liệu đồng bộ `001`) trong `lib/features/transactions/presentation/screens/transaction_detail_screen.dart` (phụ thuộc T018)
- [ ] T028 [US3] Đăng ký routes `/transactions/new`, `/transactions/:id`, `/transactions/:id/edit` cùng đủ 3 helper (`transactionNewPath`, `transactionDetailPath`, `transactionEditPath`) trong `lib/core/router/routes.dart` và thay placeholder tab Giao dịch trong `lib/core/router/app_router.dart` (phụ thuộc T019, T026, T027)

**Checkpoint**: Điều hướng trọn vẹn Danh sách → Tạo mới → Chi tiết → Sửa → Xóa mềm.

---

## Phase 6: Ảnh đính kèm với `CameraService` thật & Fallback Web (US3)

**Goal**: Tích hợp `image_picker` (`maxWidth/maxHeight = 1280`, `imageQuality = 80`) và `path_provider` (Android lưu file cục bộ, Web lưu data URI `<= 1.5 MB`), có UI xem trước/gỡ/phóng to ảnh và fallback an toàn trên Web/từ chối quyền.

- [ ] T029 [P] [US3] Tạo `lib/core/platform/camera_storage_io.dart` (lưu/xóa file ảnh trong `getApplicationDocumentsDirectory()/receipts/<uuid>.jpg`) và `lib/core/platform/camera_storage_web.dart` (kiểm tra `<= 1.5 MB`, encode/decode `data:image/jpeg;base64,...`)
- [ ] T030 [US3] Mở rộng `lib/core/platform/camera_service.dart` và tạo `lib/core/platform/camera_service_impl.dart` (dùng `image_picker`, conditional import `camera_storage_io.dart` / `camera_storage_web.dart`, bắt `PlatformException`/từ chối quyền trả `Result.failure` thân thiện, fallback chọn ảnh từ máy trên Web; `CameraServiceImpl.pickReceiptImage()` giữ nguyên chữ ký cũ và ủy quyền sang `pickImage(source: ReceiptImageSource.gallery)`; giữ nguyên constructor/stub dùng trong `test/core/platform/platform_services_test.dart` để test cũ không gãy)
- [ ] T031 [P] [US3] Tạo `lib/features/transactions/presentation/widgets/receipt_image_preview.dart` (hỗ trợ hiển thị cả file path trên Android lẫn data URI trên Web, xem phóng to trong dialog, nút gỡ ảnh khi sửa, fallback icon lỗi nếu file không còn tồn tại)
- [ ] T032 [US3] Tích hợp chọn/chụp/xem trước/gỡ ảnh đính kèm vào `TransactionFormScreen` và hiển thị phóng to trong `TransactionDetailScreen`; khi thay ảnh mới hoặc gỡ ảnh trên form sửa thì gọi `CameraService.deleteReceiptImage(oldPath)` bọc `try/catch` (lỗi dọn file không làm hỏng việc lưu giao dịch); khi soft delete giao dịch giữ nguyên file ảnh (phụ thuộc T030, T031)
- [ ] T033 [P] [US3] Bổ sung test fallback an toàn cho `CameraService` (từ chối quyền, vượt `1.5 MB` trên Web) trong `test/core/platform/platform_services_test.dart`

**Checkpoint**: Ảnh đính kèm hoạt động an toàn trên Android & Web, không crash.

---

## Phase 7: User Story 4 — Tìm kiếm không dấu & Bộ lọc đa điều kiện (Priority: P2)

**Goal**: Thanh tìm kiếm không phân biệt hoa/thường & dấu tiếng Việt (`debounce 300ms`), bottom sheet lọc đa điều kiện (khoảng ngày, loại, nhiều ví/danh mục kể cả đã lưu trữ, khoảng số tiền), chip bộ lọc, nút xóa tất cả, tổng thu/chi/số giao dịch kết quả lọc và 2 trạng thái rỗng riêng biệt.

- [ ] T034 [US4] Hoàn thiện logic tìm kiếm không dấu (`normalizeVietnamese` trên ghi chú + tên danh mục), lọc kết hợp AND (chuyển khoản tính cả nguồn/đích khi lọc ví, loại trừ khi lọc danh mục) và phân trang `30` mục/lần trong `lib/features/transactions/data/drift_transaction_repository.dart`
- [ ] T035 [P] [US4] Tạo `TransactionFilterSheet` (preset `Hôm nay`, `7 ngày`, `Tháng này`, `Tháng trước`, `Tùy chọn`, loại giao dịch, nhiều ví/danh mục có nhãn `(Đã lưu trữ)`, khoảng số tiền `min–max` kèm validation chặn `from > to` và `min > max`) trong `lib/features/transactions/presentation/widgets/transaction_filter_sheet.dart` (phụ thuộc T008, T018)
- [ ] T036 [US4] Tích hợp thanh tìm kiếm (`debounce 300ms`), nút mở `TransactionFilterSheet`, `FilterChipBar`, dòng tổng **Thu / Chi / Số giao dịch** của kết quả lọc và 2 trạng thái rỗng riêng (**"Chưa có giao dịch"** vs **"Không có kết quả phù hợp"**) vào `lib/features/transactions/presentation/screens/transactions_screen.dart` (phụ thuộc T007, T034, T035)
- [ ] T037 [P] [US4] Viết test lọc & phân trang `30` mục/trang với Drift in-memory (gồm case `2.000` giao dịch, tìm không dấu `"ca phe"` / `"an uong"`, kết hợp AND, chuyển khoản khi lọc ví & danh mục, lọc mục đã lưu trữ, kiểm tra tổng hợp trên toàn bộ tập lọc) trong `test/features/transactions/drift_transaction_repository_test.dart`
- [ ] T038 [P] [US4] Viết widget test cho `TransactionsScreen` (nhóm theo ngày, loading/empty chưa có giao dịch/empty không có kết quả/error, hiển thị chip lọc và gỡ từng chip), validation `from > to` & `min > max` trên `TransactionFilterSheet`, và hộp thoại xác nhận xóa trên `TransactionDetailScreen` trong `test/features/transactions/transactions_screen_test.dart` (phụ thuộc T027, T036)

**Checkpoint**: Tìm kiếm & lọc đa điều kiện hoàn chỉnh, cuộn mượt với hàng nghìn bản ghi.

---

## Phase 8: Providers tổng hợp trong `contracts/` cho Dashboard (`020`, `021`, `022`)

**Goal**: Bổ sung đầy đủ API/Provider báo cáo theo đúng `contracts/transactions_contracts.md` để Kiên dùng thẳng cho Dashboard, Biểu đồ, Ngân sách và Chia tiền nhóm.

- [ ] T039 [P] [US5] Triển khai các hàm `watchSummary`, `watchExpenseTotalsByCategory`, `watchCashFlowBuckets`, `watchTopExpenses`, `watchRecentTransactions` (đảm bảo loại trừ `transfer` và `deletedAt != null`) trong `lib/features/transactions/data/drift_transaction_repository.dart`
- [ ] T040 [US5] Khai báo `DateRangeQuery`, `CategoryDateRangeQuery`, `CashFlowQuery`, `TopExpensesQuery` (`Equatable`) và 6 public providers `periodSummaryProvider`, `categoryExpenseTotalsProvider`, `categoryExpenseTotalProvider` (suy ra từ `categoryExpenseTotalsProvider`, trả `AsyncValue<int>` cho `021` cảnh báo ngân sách `80%/100%`), `cashFlowBucketsProvider`, `topExpensesProvider`, `recentTransactionsProvider` trong `lib/features/transactions/presentation/providers/transaction_providers.dart` (phụ thuộc T039)
- [ ] T041 [P] [US5] Viết unit test cho toàn bộ 6 hàm/provider tổng hợp (kiểm chứng `transfer` không bị cộng vào thu/chi, `categoryExpenseTotalProvider` trả đúng tổng chi 1 danh mục trong tháng và `0` khi chưa có chi tiêu, top N giảm dần, buckets ngày/tuần/tháng đúng múi giờ) trong `test/features/transactions/transaction_reporting_test.dart` (phụ thuộc T039, T040)

**Checkpoint**: Contract báo cáo cho `020`, `021`, `022` sẵn sàng và đã được kiểm chứng tự động.

---

## Phase 9: Polish & Kiểm chứng cuối

- [ ] T042 Rà soát code mới/sửa trong `lib/features/transactions/`, `lib/core/platform/`, `lib/shared/widgets/`: không hardcode màu/size/spacing, không còn `print()`, `TODO` treo hay import thừa
- [ ] T043 Chạy `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze` (sạch lỗi), `flutter test` (100% pass) và `flutter build web` (thành công)
- [ ] T044 Kiểm thử thủ công theo `specs/011-transactions-search-filter/quickstart.md` trên **Chrome** và **Android emulator** (tạo/sửa/xóa Chi/Thu/Chuyển khoản, tìm không dấu, lọc kết hợp, đính kèm ảnh trên Web, Light/Dark mode, responsive `< 600dp` và `> 1024dp`, offline/Guest) *(task kiểm thử thủ công riêng để bạn tự tick)*

---

## Dependencies & Execution Order

- **Phase 1 (Setup, packages, normalizer, DAO, shared widgets)** → bắt buộc trước mọi phase sau.
- **Phase 2 (Domain, Repo, Providers)** → sau Phase 1.
- **Phase 3 (Form Chi/Thu)** & **Phase 4 (Chuyển khoản)** → tuần tự sau Phase 2.
- **Phase 5 (Danh sách, Chi tiết, Routes)** → sau Phase 3 & Phase 4.
- **Phase 6 (Ảnh đính kèm)** → T029–T031 làm song song được với Phase 3–5; T032 ghép vào form/chi tiết sau Phase 5.
- **Phase 7 (Tìm kiếm & Lọc)** → sau Phase 5.
- **Phase 8 (Providers tổng hợp `020`/`021`/`022`)** → sau Phase 2 (có thể chạy song song với Phase 6/7).
- **Phase 9 (Polish & Verify)** → cuối cùng.

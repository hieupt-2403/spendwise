---

description: "Task list for feature 020-dashboard-analytics (Dashboard Tổng quan & Thống kê Biểu đồ)"
---

# Tasks: Dashboard Tổng quan & Thống kê Biểu đồ

**Input**: Design documents from `specs/020-dashboard-analytics/` (`spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/dashboard_analytics_contracts.md`, `quickstart.md`)

**Prerequisites**:
- Đã tích hợp sẵn module `010-wallets-categories` và `011-transactions-search-filter` trong nhánh hiện tại.
- Chỉ được phép thêm duy nhất 1 package đã được Team Lead duyệt: **`fl_chart`**.
- **Không** thay đổi schema Drift (`schemaVersion` giữ nguyên `1`), không cần chạy `build_runner`.

**Format**: `[ID] [P?] [Story?] Description`
- **[P]**: Có thể làm song song (khác file, không phụ thuộc task chưa xong).
- **[Story]**: Gắn nhãn user story (`[US1]`, `[US2]`, `[US3]`, `[US4]`).

---

## Phase 1: Setup, Mở rộng tương thích ngược `011` & Chart Shared Widgets (Foundational)

**Purpose**: Cài đặt `fl_chart`, bổ sung `CurrencyFormatter.formatCompactVnd`, mở rộng tối thiểu không phá vỡ tương thích ngược cho module `011` (hỗ trợ tổng hợp danh mục **Thu**), và tạo 3 widget biểu đồ tái sử dụng trong `lib/shared/widgets/`.

- [x] T001 Chạy `flutter pub add fl_chart` (CHỈ 1 package duy nhất đã được Team Lead duyệt; không thêm package nào khác)
- [x] T002 [P] Bổ sung hàm thuần `formatCompactVnd(num amount)` (`0`, `500k`, `1,2 tr`, `1,5 tỷ`) vào `lib/core/utils/currency_formatter.dart` theo `MASTER.md` mục 3.3 (chỉ dùng cho nhãn trục Y biểu đồ)
- [x] T003 [P] Viết unit test cho `CurrencyFormatter.formatCompactVnd` (0, `< 1000`, nghìn, triệu, tỷ, số âm) trong `test/core/utils/currency_formatter_test.dart` (phụ thuộc T002)
- [x] T004 [P] Mở rộng tương thích ngược module `011`: thêm `aggregateCategoryTotalsByType(items, type: ...)` trong `lib/features/transactions/domain/transaction_aggregator.dart` (trả rỗng với `transfer`; giữ `aggregateExpenseByCategory` ủy quyền sang hàm mới), thêm `watchCategoryTotalsByType` trong `lib/features/transactions/domain/transaction_repository.dart`, triển khai trong `lib/features/transactions/data/drift_transaction_repository.dart` (giữ `watchExpenseTotalsByCategory` ủy quyền), và thêm `categoryIncomeTotalsProvider(DateRangeQuery)` trong `lib/features/transactions/presentation/providers/transaction_providers.dart`
- [x] T005 [P] Bổ sung unit test cho `aggregateCategoryTotalsByType`, `watchCategoryTotalsByType` và `categoryIncomeTotalsProvider` (đảm bảo loại trừ `transfer` và `deletedAt != null`, giảm dần theo `totalAmount`) trong `test/features/transactions/transaction_reporting_test.dart` (phụ thuộc T004)
- [x] T006 [P] Tạo `AppPieChart` (`AppPieChartSlice`, Donut chart dùng `fl_chart`, hỗ trợ chạm lát cắt/chú giải, tăng nhẹ `radius` khi chọn, dùng `Theme` & `AppSemanticColors`, không import feature) trong `lib/shared/widgets/app_pie_chart.dart` (phụ thuộc T001)
- [x] T007 [P] Tạo `AppBarChart` (`AppBarChartGroup`, grouped vertical bars Thu/Chi, trục Y dùng `CurrencyFormatter.formatCompactVnd`, tooltip đầy đủ `CurrencyFormatter.formatVnd`, luôn bảo đảm `maxY > 0` và `interval > 0`) trong `lib/shared/widgets/app_bar_chart.dart` (phụ thuộc T001, T002)
- [x] T008 [P] Tạo `AppLineChart` (`AppLineChartPoint`, hai đường cong `isCurved: true` + `preventCurveOverShooting: true`, nền tint `8%`, ẩn/hiện nhãn trục X theo `showAxisLabel`, tooltip đầy đủ VND nguyên, luôn bảo đảm `maxY > 0` và `interval > 0`) trong `lib/shared/widgets/app_line_chart.dart` (phụ thuộc T001, T002)
- [x] T009 Export `app_pie_chart.dart`, `app_bar_chart.dart`, `app_line_chart.dart` trong `lib/shared/widgets/widgets.dart` (phụ thuộc T006–T008)

**Checkpoint**: Nền tảng `fl_chart`, helper rút gọn tiền tệ, provider tổng hợp Thu (`011`) và 3 chart widget dùng chung đã sẵn sàng.

---

## Phase 2: User Story 1 — Dashboard Tổng quan tài chính hàng ngày (Priority: P1) 🎯 MVP

**Goal**: Xây dựng tab **Tổng quan (`/`)** gồm Tổng số dư tài sản (ẩn/hiện `•••••• ₫`), KPI Thu/Chi/Chênh lệch tháng hiện tại (không tính chuyển khoản), Thẻ các ví đang hoạt động, nút nhập nhanh giao dịch và 7 giao dịch gần đây kèm `"Xem tất cả"`.

**Independent Test**: Tạo 2 ví active + 1 ví lưu trữ + các giao dịch Chi/Thu/Chuyển khoản trong tháng hiện tại (offline Guest). Mở `/` kiểm chứng Tổng số dư không cộng ví lưu trữ, Thu/Chi/Chênh lệch đúng, toggle ẩn số dư hoạt động, hiển thị đúng 7 giao dịch mới nhất, điều hướng sang `/transactions/new`, `/transactions/:id`, `/transactions`, `/wallets`.

- [x] T010 [P] [US1] Tạo `DashboardConstraints` (`recentTransactionsLimit = 7`) trong `lib/features/dashboard/domain/dashboard_constants.dart`
- [x] T011 [P] [US1] Tạo `privacyBalanceHiddenProvider` (`NotifierProvider`, mặc định `false`, chỉ lưu trong phiên), `currentMonthDateRangeProvider`, `currentMonthSummaryProvider` (ủy quyền `periodSummaryProvider`), và `dashboardRecentTransactionsProvider` (ủy quyền `recentTransactionsProvider(7)`) trong `lib/features/dashboard/presentation/providers/dashboard_providers.dart` (phụ thuộc T010)
- [x] T012 [P] [US1] Tạo `OverviewBalanceCard` (hiển thị Tổng số dư `displayMedium`/`displayLarge`, `tabular figures`, số dư âm màu `danger`, nút mắt ẩn/hiện `•••••• ₫`, nút nhập nhanh mở `/transactions/new`) trong `lib/features/dashboard/presentation/widgets/overview_balance_card.dart`
- [x] T013 [P] [US1] Tạo `OverviewKpiRow` (3 ô: Thu tháng `+... ₫` màu `income`, Chi tháng `-... ₫` màu `expense`, Chênh lệch thu–chi `>0` `+` `income` / `<0` `-` `expense` / `=0` trung tính `onSurface`, hỗ trợ ẩn số dư) trong `lib/features/dashboard/presentation/widgets/overview_kpi_row.dart`
- [x] T014 [P] [US1] Tạo `DashboardWalletsSection` (`AppSectionHeader` `"Ví của bạn"` kèm nút `"Quản lý ví"` → `/wallets`, cuộn ngang trên Mobile / lưới nhiều cột trên màn rộng, ẩn số dư đồng bộ, empty state dẫn sang `/wallets/new`) trong `lib/features/dashboard/presentation/widgets/dashboard_wallets_section.dart`
- [x] T015 [P] [US1] Tạo `RecentTransactionsSection` (`AppSectionHeader` `"Giao dịch gần đây"` kèm `"Xem tất cả"` → `/transactions`, dùng `TransactionTile` compact, tra cứu tên/icon/màu từ `allCategoriesMapProvider` & `allWalletsMapProvider` kể cả mục lưu trữ, chạm mở `/transactions/:id`, empty state hướng dẫn thêm giao dịch đầu tiên) trong `lib/features/dashboard/presentation/widgets/recent_transactions_section.dart`
- [x] T016 [US1] Tạo `DashboardScreen` (layout responsive: `< 600dp` 1 cột dọc; `>= 600dp` lưới 2 cột căn giữa `maxWidth = 1120dp`; đầy đủ `AppLoading`, `AppEmptyState`, `AppErrorView` kèm nút Thử lại; FAB nhập nhanh giao dịch) trong `lib/features/dashboard/presentation/screens/dashboard_screen.dart` (phụ thuộc T011–T015)
- [x] T017 [P] [US1] Viết widget test cho `DashboardScreen` (tổng tài sản bỏ qua ví lưu trữ, Thu/Chi/Chênh lệch không tính chuyển khoản, toggle ẩn/hiện số dư `•••••• ₫`, hiển thị 7 giao dịch gần đây, trạng thái rỗng chưa có ví/giao dịch, lỗi + Thử lại, responsive `< 600dp` & `> 1024dp`) trong `test/features/dashboard/dashboard_screen_test.dart` (phụ thuộc T016)

**Checkpoint**: Tab **Tổng quan** hoàn chỉnh, có thể kiểm thử và demo độc lập như MVP.

---

## Phase 3: User Story 2 — Kỳ thời gian & Pie chart cơ cấu Chi/Thu (Priority: P1)

**Goal**: Xây dựng tầng domain kỳ thời gian (`Tuần`/`Tháng`/`Năm`, `Kỳ trước`/`Kỳ sau` khóa kỳ tương lai), hàm thuần chuẩn hóa dữ liệu biểu đồ (gộp nhóm `> 6` danh mục thành Top 5 + `"Khác (N danh mục)"`, zero-fill, `%`, `computeNiceAxisMax`), provider cho `analytics`, thanh chọn kỳ và card Pie chart chuyển đổi `Chi`/`Thu`.

**Independent Test**: Unit test `AnalyticsPeriod` và `analytics_chart_mapper` (bao gồm năm nhuận, biên tháng, zero-fill `T2–CN`/`T1–T12`, gộp `> 6` danh mục, `maxY > 0`). Kiểm chứng trên UI chuyển đổi `Tuần`/`Tháng`/`Năm`, `Kỳ trước`/`Kỳ sau` và chạm lát cắt/chú giải Pie chart (`Chi`/`Thu`).

- [x] T018 [P] [US2] Tạo `AnalyticsPeriodType` (`week`, `month`, `year`) và `AnalyticsPeriod` (`Equatable`, `current`, `previous`, `next` chặn tương lai, `canGoNext`, `toDateRangeQuery`, `toBarCashFlowQuery`, `toLineCashFlowQuery`, nhãn tiếng Việt) trong `lib/features/analytics/domain/analytics_period.dart`
- [x] T019 [P] [US2] Tạo `CategoryPieSlice`, `CategoryPieData`, `ChartSeriesPoint` (`Equatable`, ràng buộc `amount >= 1`, `percentage` trong `(0, 100]`, `isOtherGroup`) trong `lib/features/analytics/domain/analytics_chart_models.dart`
- [x] T020 [P] [US2] Tạo hàm thuần `buildCategoryPieData` (tối đa 5 lát lớn nhất + gộp nhóm `"Khác (N danh mục)"` màu `cat12` chỉ số `11` khi `> 6` danh mục; `legendItems` giữ đủ), `formatPiePercentage` (`<0,1%` hoặc 1 chữ số thập phân), `fillCashFlowSeries` (zero-fill cho Tuần→7 ngày `T2–CN`, Tháng→tuần/28–31 ngày, Năm→12 tháng `T1–T12`), và `computeNiceAxisMax` (`>= 1000`) trong `lib/features/analytics/domain/analytics_chart_mapper.dart` (phụ thuộc T018, T019)
- [x] T021 [P] [US2] Viết unit test cho `AnalyticsPeriod` (Tuần bắt đầu Thứ 2, Tháng 2 năm nhuận 29 ngày/không nhuận 28 ngày, Năm `01/01–31/12`, `previous`/`next` và khóa `canGoNext` ở kỳ hiện tại) trong `test/features/analytics/analytics_period_test.dart` (phụ thuộc T018)
- [x] T022 [P] [US2] Viết unit test cho `analytics_chart_mapper` (Pie `<= 6` vs `> 6` danh mục gộp nhóm, `%` nhỏ `<0,1%`, zero-fill `Tuần`/`Tháng` tuần & ngày/`Năm`, `computeNiceAxisMax` khi toàn `0` và khi số hàng tỷ) trong `test/features/analytics/analytics_chart_mapper_test.dart` (phụ thuộc T020)
- [x] T023 [US2] Tạo `analyticsPeriodProvider`, `analyticsPieTypeProvider`, `analyticsSelectedSliceIdProvider` (tự reset khi đổi kỳ hoặc đổi `Chi`/`Thu`), `analyticsSummaryProvider`, `analyticsPieDataProvider`, `analyticsBarSeriesProvider`, `analyticsLineSeriesProvider`, `analyticsTopExpensesProvider` trong `lib/features/analytics/presentation/providers/analytics_providers.dart` (phụ thuộc T004, T018–T020)
- [x] T024 [P] [US2] Tạo `PeriodSelectorBar` (`SegmentedButton` `Tuần` / `Tháng` / `Năm` + nút `Kỳ trước` / nhãn kỳ / nút `Kỳ sau` bị khóa khi `!canGoNext`, vùng chạm `>= 48dp`) trong `lib/features/analytics/presentation/widgets/period_selector_bar.dart`
- [x] T025 [P] [US2] Tạo `CategoryBreakdownCard` (toggle `Chi`/`Thu`, `AppPieChart` ánh xạ màu bằng `ColorPicker.indexOfHex` + `AppSemanticColors.of(context).categoryColorAt`, chạm lát cắt hoặc dòng chú giải nổi bật & hiển thị số tiền VND + `%`, chú giải đầy đủ cả danh mục lưu trữ, empty state riêng từng tab `Chi`/`Thu`) trong `lib/features/analytics/presentation/widgets/category_breakdown_card.dart` (phụ thuộc T006, T023)

**Checkpoint**: Bộ chọn kỳ và biểu đồ tròn cơ cấu Chi/Thu hoàn tất kèm unit test dữ liệu biểu đồ.

---

## Phase 4: User Story 3 & 4 — Biểu đồ Cột/Đường, Top 5, Gắn Route & Responsive (Priority: P2)

**Goal**: Hoàn thiện Bar chart Thu/Chi, Line chart xu hướng, Top 5 khoản chi lớn nhất, lắp ráp `AnalyticsScreen` responsive Light/Dark, và gắn `DashboardScreen`/`AnalyticsScreen` vào `appRouterProvider`.

**Independent Test**: Mở `/statistics` với dữ liệu rải rác & chuyển khoản lớn → Bar/Line chart zero-fill đúng mốc, tooltip hiển thị đầy đủ VND, Top 5 không chứa chuyển khoản và chạm mở `/transactions/:id`. Kiểm tra Light/Dark, `< 600dp` (1 cột) và `>= 600dp` (nhiều cột `maxWidth = 1120dp`).

- [x] T026 [P] [US3] Tạo `CashFlowBarCard` (dùng `AppBarChart`, màu `semantic.income` cho Thu & `semantic.expense` cho Chi, chú giải nhỏ hai màu, empty state khi toàn bộ mốc bằng `0`) trong `lib/features/analytics/presentation/widgets/cash_flow_bar_card.dart` (phụ thuộc T007, T023)
- [x] T027 [P] [US3] Tạo `CashFlowLineCard` (dùng `AppLineChart`, hiển thị xu hướng Thu & Chi liên tục, chú giải hai màu, empty state khi toàn bộ mốc bằng `0`) trong `lib/features/analytics/presentation/widgets/cash_flow_line_card.dart` (phụ thuộc T008, T023)
- [x] T028 [P] [US3] Tạo `TopExpensesCard` (hiển thị Top 5 khoản chi lớn nhất giảm dần dùng `TransactionTile` compact, tra cứu từ `allCategoriesMapProvider`, chạm mở `/transactions/:id`, empty state khi kỳ không có khoản chi) trong `lib/features/analytics/presentation/widgets/top_expenses_card.dart` (phụ thuộc T023)
- [x] T029 [US4] Tạo `AnalyticsScreen` (lắp ghép `PeriodSelectorBar`, hàng tóm tắt Thu/Chi/Chênh lệch kỳ, `CategoryBreakdownCard`, `CashFlowBarCard`, `CashFlowLineCard`, `TopExpensesCard`; responsive `< 600dp` 1 cột / `>= 600dp` lưới 2 cột căn giữa `maxWidth = 1120dp`; đầy đủ `AppLoading`, `AppEmptyState` khi kỳ chưa có giao dịch kèm CTA thêm giao dịch, `AppErrorView` kèm nút Thử lại) trong `lib/features/analytics/presentation/screens/analytics_screen.dart` (phụ thuộc T024–T028)
- [x] T030 [US4] Thay thế `HomePlaceholderScreen` của `AppRoutes.overview` (`/`) bằng `DashboardScreen` và `AppRoutes.statistics` (`/statistics`) bằng `AnalyticsScreen` trong `lib/core/router/app_router.dart` (phụ thuộc T016, T029)
- [x] T031 [P] [US3] Viết widget test cho `AnalyticsScreen` (mặc định kỳ `Tháng` & khóa `Kỳ sau`, chuyển `Tuần`/`Tháng`/`Năm` & `Kỳ trước`/`Kỳ sau`, toggle Pie `Chi`/`Thu`, Top 5 bỏ qua chuyển khoản, trạng thái rỗng/lỗi, responsive `< 600dp` & `> 1024dp`) trong `test/features/analytics/analytics_screen_test.dart` (phụ thuộc T029)

**Checkpoint**: Cả 2 tab **Tổng quan** và **Thống kê** đã tích hợp vào `GoRouter` và pass widget test.

---

## Phase 5: Polish, Kiểm chứng tự động & Kiểm thử thủ công

**Purpose**: Đảm bảo sạch chuẩn Hiến pháp (không hardcode style, không `print()`/`TODO` treo), pass toàn bộ analyze/test/build web, và thực hiện kiểm thử thủ công đa nền tảng.

- [x] T032 Rà soát code mới/sửa trong `lib/features/dashboard/`, `lib/features/analytics/`, `lib/shared/widgets/app_*_chart.dart`, `lib/features/transactions/`: không hardcode màu/fontSize/spacing, không còn `print()`, `TODO` treo hay unused imports
- [x] T033 Chạy `flutter pub get`, `flutter analyze` (sạch lỗi), `flutter test` (100% pass) và `flutter build web` (thành công)
- [x] T034 Kiểm thử thủ công theo `specs/020-dashboard-analytics/quickstart.md` trên **Chrome** và **Android emulator** (Tổng quan KPI/ví/ẩn số dư/7 giao dịch gần đây, Thống kê `Tuần`/`Tháng`/`Năm`/Pie `Chi`/`Thu` > 6 danh mục/Bar/Line/Top 5, Light/Dark mode, responsive `< 600dp` và `> 1024dp`, offline/Guest) *(task kiểm thử thủ công riêng để tự tick)*

---

## Dependencies & Execution Order

- **Phase 1 (Setup, `formatCompactVnd`, mở rộng `011`, 3 chart widgets)**: T001 chặn T006–T008; T002, T004 chạy song song được với T001; T009 sau T006–T008.
- **Phase 2 (US1 — Dashboard Tổng quan)**: bắt đầu ngay sau khi có nền tảng tối thiểu (chỉ cần `010`/`011` sẵn có + T010–T016).
- **Phase 3 (US2 — Kỳ thời gian & Pie chart)**: T018–T022 song song được; T023 sau T004 & T018–T020; T025 sau T006 & T023.
- **Phase 4 (US3 & US4 — Bar/Line/Top 5, `AnalyticsScreen`, Routes)**: T026–T028 song song sau T007–T008 & T023; T029 sau T024–T028; T030 sau T016 & T029.
- **Phase 5 (Polish & Verify)**: sau Phase 2–4; T034 là task kiểm thử thủ công riêng ở cuối.

### Parallel Opportunities

- **Phase 1**: `[T002, T004]` chạy song song với `T001`; sau `T001` chạy `[T006, T007, T008]` song song.
- **Phase 2**: `[T010, T012, T013, T014, T015]` chạy song song.
- **Phase 3**: `[T018, T019]` → `[T020, T021]`; `[T024, T025]` chạy song song với test `T022`.
- **Phase 4**: `[T026, T027, T028]` chạy song song.

## Implementation Strategy

- **MVP First**: Hoàn thành Phase 1 (phần `T001`–`T005`) + Phase 2 (`US1` Dashboard Tổng quan) là đã có màn hình chính `/` hoạt động và kiểm thử độc lập.
- **Incremental Delivery**: Tiếp tục Phase 3 (`US2` Pie chart Chi/Thu) → Phase 4 (`US3/US4` Bar/Line/Top 5 + gắn routes) → Phase 5 (Polish, `flutter analyze`/`test`/`build web`, test tay `T034`).

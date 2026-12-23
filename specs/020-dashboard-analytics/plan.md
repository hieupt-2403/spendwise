# Implementation Plan: Dashboard Tổng quan & Thống kê Biểu đồ

**Branch**: `feat/kien-dashboard-analytics` | **Date**: 2026-12-23 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/020-dashboard-analytics/spec.md`

## Summary

Triển khai hai tab cốt lõi của SpendWise:
- **Tổng quan (`/`)** (`lib/features/dashboard/`): Tổng số dư tài sản, Thu/Chi tháng hiện tại, Chênh lệch thu–chi, nút ẩn/hiện số dư (`•••••• ₫`), Thẻ các ví đang hoạt động, nút nhập nhanh giao dịch (`/transactions/new`), và 7 giao dịch gần đây kèm `"Xem tất cả"`.
- **Thống kê (`/statistics`)** (`lib/features/analytics/`): Bộ chọn kỳ `Tuần / Tháng / Năm` + `Kỳ trước / Kỳ sau`, **Pie/Donut chart** cơ cấu theo danh mục (chuyển `Chi`/`Thu`, gộp nhóm `> 6` danh mục thành Top 5 + `"Khác (N danh mục)"`, chạm lát cắt/chú giải xem tiền & `%`), **Bar chart** so sánh Thu/Chi (Tuần→ngày, Tháng→tuần, Năm→tháng), **Line chart** xu hướng Thu/Chi (Tuần→ngày, Tháng→ngày, Năm→tháng), và **Top 5 khoản chi lớn nhất**.

Tái sử dụng hoàn toàn các provider từ `010` và `011`; bổ sung tối thiểu tương thích ngược `aggregateCategoryTotalsByType` / `watchCategoryTotalsByType` / `categoryIncomeTotalsProvider` vào `011` để phục vụ Pie chart chế độ Thu mà không viết lại logic tổng hợp ở `020`. Dùng duy nhất package mới được duyệt là **`fl_chart`**, tách 3 widget biểu đồ tái sử dụng vào `lib/shared/widgets/`. Không thay đổi schema Drift.

## Technical Context

**Language/Version**: Dart `^3.14.0`, Flutter (Material 3)

**Primary Dependencies**: `flutter_riverpod` (`^3.5.0`), `go_router` (`^18.2.1`), `intl` (`^0.20.3`), `equatable` (`^3.0.0`), `drift` (`^2.36.0`), `fl_chart` *(package duy nhất được thêm, Team Lead đã duyệt)*

**Storage**: Drift SQLite cục bộ (Android) / WASM SQLite (Web) thông qua repository của `010` và `011`. **Không đổi `schemaVersion`** (giữ `1`).

**Testing**: `flutter_test` (unit test cho `CurrencyFormatter.formatCompactVnd`, bổ sung reporting `011`, `AnalyticsPeriod`, `analytics_chart_mapper`; widget test cho `DashboardScreen` và `AnalyticsScreen`).

**Target Platform**: Android (mobile) và Web (Chrome — mobile/tablet/desktop viewport)

**Project Type**: Feature-first Flutter mobile + web app

**Performance Goals**: Phản hồi chuyển kỳ (`Tuần`/`Tháng`/`Năm`), đổi `Chi`/`Thu` trên Pie chart và tương tác tooltip `< 500ms` với ~2.000 giao dịch cục bộ.

**Constraints**: Offline-first & Guest; không hardcode màu/fontSize/spacing trong `lib/features/`; hỗ trợ Light/Dark và responsive `< 600dp` / `600–1024dp` / `> 1024dp` (`maxWidth = 1120dp`); VND số nguyên `int`, `tabular figures`; loại trừ `transfer` và `deletedAt != null`; `flutter analyze` sạch lỗi.

**Scale/Scope**: 2 màn hình chính (`DashboardScreen`, `AnalyticsScreen`), 3 widget biểu đồ dùng chung (`AppPieChart`, `AppBarChart`, `AppLineChart`), mở rộng nhỏ tương thích ngược vào `011` (4 file nguồn + 1 file test).

## Constitution Check

*GATE: Đánh giá cả trước Phase 0 và sau Phase 1 design.*

| Nguyên tắc | Đánh giá Trước / Sau thiết kế | Trạng thái |
| --- | --- | --- |
| I. Kiến trúc & Stack | Feature-first `lib/features/dashboard/`, `lib/features/analytics/`; Riverpod + `go_router` + Drift; không API key/secret | ✅ Pass |
| II. UI Nhất quán | Dùng `Theme.of(context)`, `AppSemanticColors.of(context)` (palette 12 màu Light/Dark), `ColorPicker.indexOfHex`, `AppSpacing`, `AppRadius`, `AppTypography.tabular`, Shared Widgets (`AppCard`, `AppButton`, `AppEmptyState`, `AppErrorView`, `AppLoading`, `AppSectionHeader`, `TransactionTile`, `CategoryIcon`); Light/Dark & Mobile/Web | ✅ Pass |
| III. Kiểm soát Dependency | Chỉ thêm duy nhất `fl_chart` (đã được Team Lead phê duyệt trong `PROGRESS.md`); không có package trùng vai trò | ✅ Pass |
| IV. Đa nền tảng An toàn | `fl_chart` render thuần Flutter/Canvas trên cả Android & Web; không truy cập API phần cứng native | ✅ Pass |
| V. Ổn định (Zero-Crash) | Mọi `AsyncValue` có trạng thái `loading`/`empty`/`error` kèm nút **Thử lại**; bảo đảm `maxY > 0` và `interval > 0` cho biểu đồ; không chia `0` khi `totalAmount == 0`; `flutter analyze` sạch | ✅ Pass |
| VI. Quy trình Nhóm | Nhánh `feat/kien-dashboard-analytics`; thư mục `specs/020-dashboard-analytics` (đúng dải `020–029` của Kiên); cập nhật `PROGRESS.md`; không viết code khi chưa tới bước implement; không push `main` | ✅ Pass |
| VII. Chất lượng Code | Đặt tên Dart chuẩn; tách widget nhỏ gọn; unit test xử lý dữ liệu biểu đồ + widget test màn chính; không `print()`/`TODO` treo | ✅ Pass |

## Project Structure

### Documentation (this feature)

```text
specs/020-dashboard-analytics/
├── spec.md                                 # Đặc tả + Clarifications (5 quyết định)
├── checklists/
│   └── requirements.md                     # Checklist kiểm chứng chất lượng đặc tả
├── research.md                             # Quyết định kỹ thuật Phase 0
├── data-model.md                           # Mô hình dữ liệu domain/presentation Phase 1
├── contracts/
│   └── dashboard_analytics_contracts.md    # Hợp đồng provider, bổ sung 011, chart widgets, routes
├── quickstart.md                           # Hướng dẫn kiểm tra tự động & thủ công
├── plan.md                                 # File này
└── tasks.md                                # Danh sách task theo phase
```

### Source Code (repository root)

```text
lib/
├── core/
│   ├── router/
│   │   └── app_router.dart                 # Thay 2 placeholder `/` và `/statistics`
│   └── utils/
│       └── currency_formatter.dart         # Bổ sung formatCompactVnd(num) cho trục Y biểu đồ
├── shared/
│   └── widgets/
│       ├── app_pie_chart.dart              # [MỚI] Donut chart tái sử dụng (fl_chart)
│       ├── app_bar_chart.dart              # [MỚI] Grouped Bar chart tái sử dụng (fl_chart)
│       ├── app_line_chart.dart             # [MỚI] Dual Line chart tái sử dụng (fl_chart)
│       └── widgets.dart                    # Export thêm 3 chart widget mới
├── features/
│   ├── transactions/                       # [MỞ RỘNG NHỎ, TƯƠNG THÍCH NGƯỢC 011]
│   │   ├── domain/
│   │   │   ├── transaction_aggregator.dart # Thêm aggregateCategoryTotalsByType; giữ aggregateExpenseByCategory
│   │   │   └── transaction_repository.dart # Thêm watchCategoryTotalsByType
│   │   ├── data/
│   │   │   └── drift_transaction_repository.dart # Implement watchCategoryTotalsByType; delegate expense
│   │   └── presentation/providers/
│   │       └── transaction_providers.dart  # Thêm categoryIncomeTotalsProvider(DateRangeQuery)
│   ├── dashboard/                          # [MỚI - 020]
│   │   ├── domain/
│   │   │   └── dashboard_constants.dart    # recentTransactionsLimit = 7
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── dashboard_providers.dart
│   │       ├── screens/
│   │       │   └── dashboard_screen.dart   # Tab Tổng quan (responsive 1 cột / nhiều cột)
│   │       └── widgets/
│   │           ├── overview_balance_card.dart
│   │           ├── overview_kpi_row.dart
│   │           ├── dashboard_wallets_section.dart
│   │           └── recent_transactions_section.dart
│   └── analytics/                          # [MỚI - 020]
│       ├── domain/
│       │   ├── analytics_period.dart       # AnalyticsPeriodType, AnalyticsPeriod (prev/next/queries)
│       │   ├── analytics_chart_models.dart # CategoryPieSlice, CategoryPieData, ChartSeriesPoint
│       │   └── analytics_chart_mapper.dart # Zero-fill, gộp Top 5 + Khác, % & niceAxisMax
│       └── presentation/
│           ├── providers/
│           │   └── analytics_providers.dart
│           ├── screens/
│           │   └── analytics_screen.dart   # Tab Thống kê (responsive 1 cột / nhiều cột)
│           └── widgets/
│               ├── period_selector_bar.dart
│               ├── category_breakdown_card.dart
│               ├── cash_flow_bar_card.dart
│               ├── cash_flow_line_card.dart
│               └── top_expenses_card.dart

test/
├── core/utils/
│   └── currency_formatter_test.dart        # Bổ sung test formatCompactVnd
├── features/
│   ├── transactions/
│   │   └── transaction_reporting_test.dart # Bổ sung test watchCategoryTotalsByType & income provider
│   ├── dashboard/
│   │   └── dashboard_screen_test.dart      # Widget test Tổng quan (KPI, ví, ẩn số dư, empty/error, responsive)
│   └── analytics/
│       ├── analytics_period_test.dart      # Unit test Tuần/Tháng/Năm, năm nhuận, chặn tương lai
│       ├── analytics_chart_mapper_test.dart # Unit test zero-fill, gộp >6 danh mục, %, niceAxisMax
│       └── analytics_screen_test.dart      # Widget test Thống kê (chuyển kỳ, Pie Chi/Thu, Top 5, empty)
```

**Structure Decision**: Tuân thủ đúng kiến trúc feature-first (`lib/features/dashboard/`, `lib/features/analytics/`), tận dụng trực tiếp provider `010`/`011` và `ColorPicker.indexOfHex`, đặt 3 widget biểu đồ chung vào `lib/shared/widgets/`, và giữ thay đổi trong `lib/features/transactions/` ở mức tối thiểu không phá vỡ tương thích ngược.

## Complexity Tracking

Không có vi phạm Hiến pháp. Ngoại lệ kỹ thuật duy nhất được ghi nhận minh bạch:
- Chạm tối thiểu 4 file nguồn nhỏ của module `011` (`transaction_aggregator.dart`, `transaction_repository.dart`, `drift_transaction_repository.dart`, `transaction_providers.dart`) chỉ để bổ sung API/provider tổng hợp **Thu** theo danh mục (`categoryIncomeTotalsProvider`) theo đúng yêu cầu *"nếu thiếu hàm thì bổ sung vào module 011 và ghi rõ trong plan"*. Toàn bộ API cũ giữ nguyên chữ ký 100%.

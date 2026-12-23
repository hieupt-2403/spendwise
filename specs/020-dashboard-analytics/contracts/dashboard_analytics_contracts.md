# Interface & Provider Contracts: `020-dashboard-analytics`

Tài liệu này mô tả đầy đủ các provider, mở rộng không phá vỡ tương thích ngược của `011`, widget biểu đồ dùng chung trong `lib/shared/widgets/`, và routes mà module `020` sử dụng hoặc xuất ra cho `021` / `022`.

---

## 1. Bổ sung tương thích ngược vào Module `011` (`lib/features/transactions/`)

Lý do: Module `011` hiện chỉ có hàm/provider tổng hợp **Chi** theo danh mục (`watchExpenseTotalsByCategory` / `categoryExpenseTotalsProvider`), chưa hỗ trợ **Thu** theo danh mục cho Pie chart của `020`.

### 1.1. Domain Aggregator (`lib/features/transactions/domain/transaction_aggregator.dart`)
```dart
/// Tổng hợp theo danh mục cho [type] (`expense` hoặc `income`).
/// Trả về list rỗng nếu [type] == `TransactionType.transfer`.
/// Sắp xếp giảm dần theo `totalAmount`, sau đó tăng dần theo `categoryId`.
List<CategoryExpenseTotal> aggregateCategoryTotalsByType(
  List<TransactionModel> items, {
  required TransactionType type,
});

// Hàm cũ giữ nguyên chữ ký, ủy quyền sang aggregateCategoryTotalsByType:
List<CategoryExpenseTotal> aggregateExpenseByCategory(
  List<TransactionModel> items,
);
```

### 1.2. Repository (`lib/features/transactions/domain/transaction_repository.dart` & `data/drift_transaction_repository.dart`)
```dart
/// Tổng thu hoặc tổng chi theo từng danh mục trong `[start, end]`.
/// Loại trừ giao dịch đã xóa mềm và `transfer`.
Stream<List<CategoryExpenseTotal>> watchCategoryTotalsByType({
  required DateTime start,
  required DateTime end,
  required TransactionType type,
  Set<String> walletIds = const {},
});

// watchExpenseTotalsByCategory giữ nguyên chữ ký, ủy quyền sang watchCategoryTotalsByType(type: TransactionType.expense).
```

### 1.3. Public Provider (`lib/features/transactions/presentation/providers/transaction_providers.dart`)
| Provider mới | Kiểu trả về | Mô tả |
| --- | --- | --- |
| `categoryIncomeTotalsProvider(DateRangeQuery)` | `StreamProvider.family<List<CategoryExpenseTotal>, DateRangeQuery>` | Tổng thu theo từng danh mục trong `[start, end]`, giảm dần theo số tiền |

---

## 2. Public Providers tái sử dụng từ `010` và `011` (KHÔNG sửa đổi)

| Nguồn | Provider | Mục đích trong `020` |
| --- | --- | --- |
| `010` | `totalAssetsProvider` | Tổng số dư trên Dashboard (chỉ ví chưa lưu trữ) |
| `010` | `walletsProvider` | Danh sách ví đang hoạt động trên Dashboard |
| `010` | `allCategoriesMapProvider` | Tra cứu tên, màu, icon danh mục (gồm đã lưu trữ) cho Pie chart, Top 5, Giao dịch gần đây |
| `010` | `allWalletsMapProvider` | Tra cứu thông tin ví (gồm đã lưu trữ) nếu cần hiển thị phụ đề |
| `011` | `periodSummaryProvider(DateRangeQuery)` | Thu tháng, Chi tháng, Chênh lệch thu–chi (Dashboard) & tóm tắt kỳ (Thống kê) |
| `011` | `categoryExpenseTotalsProvider(DateRangeQuery)` | Pie chart chế độ **Chi** |
| `011` | `cashFlowBucketsProvider(CashFlowQuery)` | Dữ liệu thô cho Bar chart & Line chart (trước khi zero-fill) |
| `011` | `topExpensesProvider(TopExpensesQuery)` | Top 5 khoản chi lớn nhất của kỳ |
| `011` | `recentTransactionsProvider(int limit)` | 7 giao dịch gần đây trên Dashboard |

---

## 3. Providers mới của `020`

### 3.1. Dashboard (`lib/features/dashboard/presentation/providers/dashboard_providers.dart`)
| Provider | Kiểu trả về | Mô tả |
| --- | --- | --- |
| `privacyBalanceHiddenProvider` | `NotifierProvider<PrivacyBalanceNotifier, bool>` | Trạng thái ẩn/hiện số dư (`•••••• ₫`) trong phiên |
| `currentMonthDateRangeProvider` | `Provider<DateRangeQuery>` | Khoảng `[đầu tháng, cuối tháng]` địa phương của tháng hiện tại |
| `currentMonthSummaryProvider` | `Provider<AsyncValue<TransactionSummary>>` | Ủy quyền sang `periodSummaryProvider(currentMonthDateRangeProvider)` |
| `dashboardRecentTransactionsProvider` | `Provider<AsyncValue<List<TransactionModel>>>` | Ủy quyền sang `recentTransactionsProvider(7)` |

### 3.2. Analytics (`lib/features/analytics/presentation/providers/analytics_providers.dart`)
| Provider | Kiểu trả về | Mô tả |
| --- | --- | --- |
| `analyticsPeriodProvider` | `NotifierProvider<AnalyticsPeriodNotifier, AnalyticsPeriod>` | Kỳ thống kê đang chọn (`setType`, `goPrevious`, `goNext`, mặc định `month` hiện tại) |
| `analyticsPieTypeProvider` | `NotifierProvider<AnalyticsPieTypeNotifier, TransactionType>` | Loại cơ cấu Pie chart (`expense` mặc định / `income`) |
| `analyticsSelectedSliceIdProvider` | `NotifierProvider<AnalyticsSelectedSliceNotifier, String?>` | ID lát cắt / dòng chú giải đang được chọn (tự reset khi đổi kỳ hoặc đổi `Chi`/`Thu`) |
| `analyticsSummaryProvider` | `Provider<AsyncValue<TransactionSummary>>` | Tóm tắt Thu / Chi / Chênh lệch của kỳ đang chọn |
| `analyticsPieDataProvider` | `Provider<AsyncValue<CategoryPieData>>` | Dữ liệu Pie chart + chú giải đầy đủ (kết hợp `categoryExpenseTotalsProvider`/`categoryIncomeTotalsProvider` + `allCategoriesMapProvider`) |
| `analyticsBarSeriesProvider` | `Provider<AsyncValue<List<ChartSeriesPoint>>>` | Dữ liệu Bar chart đã zero-fill (Tuần→ngày, Tháng→tuần, Năm→tháng) |
| `analyticsLineSeriesProvider` | `Provider<AsyncValue<List<ChartSeriesPoint>>>` | Dữ liệu Line chart đã zero-fill (Tuần→ngày, Tháng→ngày, Năm→tháng) |
| `analyticsTopExpensesProvider` | `Provider<AsyncValue<List<TransactionModel>>>` | Top 5 khoản chi lớn nhất của kỳ đang chọn |

---

## 4. Helper mới trong `lib/core/utils/currency_formatter.dart`

```dart
/// Định dạng rút gọn có kiểm soát cho trục Y biểu đồ (`0`, `500k`, `1,2 tr`, `1,5 tỷ`).
/// Theo `MASTER.md` mục 3.3 — KHÔNG dùng cho TransactionTile hoặc KPI chính.
static String formatCompactVnd(num amount);
```

---

## 5. Shared Chart Widget Contracts (`lib/shared/widgets/`)

Tất cả widget dùng `fl_chart`, `AppSemanticColors.of(context)`, `Theme.of(context)`, `AppTypography.tabular`, **không** import feature `dashboard`/`analytics` và được export trong `lib/shared/widgets/widgets.dart`.

### 5.1. `AppPieChart` (`lib/shared/widgets/app_pie_chart.dart`)
- Model: `AppPieChartSlice({required String id, required String label, required num value, required Color color})`
- Props: `List<AppPieChartSlice> slices`, `String? selectedId`, `ValueChanged<String?>? onSliceSelected`, `String? centerLabel`, `String? centerValue`, `double size = 200`
- Hành vi: Donut chart có `centerSpaceRadius`, chạm lát cắt kích hoạt `onSliceSelected` (nhấn lại bỏ chọn), lát đang chọn tăng nhẹ `radius` và độ nổi.

### 5.2. `AppBarChart` (`lib/shared/widgets/app_bar_chart.dart`)
- Model: `AppBarChartGroup({required String axisLabel, required String tooltipLabel, required num primaryValue, required num secondaryValue})`
- Props: `List<AppBarChartGroup> groups`, `required Color primaryColor`, `required Color secondaryColor`, `required String primaryLabel`, `required String secondaryLabel`, `double height = 220`
- Hành vi: Grouped vertical bars, nhãn trục Y dùng `CurrencyFormatter.formatCompactVnd`, chạm/hover hiện tooltip đầy đủ `CurrencyFormatter.formatVnd`, tự bảo đảm `maxY > 0` và `interval > 0`.

### 5.3. `AppLineChart` (`lib/shared/widgets/app_line_chart.dart`)
- Model: `AppLineChartPoint({required String axisLabel, required String tooltipLabel, required num primaryValue, required num secondaryValue, bool showAxisLabel = true})`
- Props: `List<AppLineChartPoint> points`, `required Color primaryColor`, `required Color secondaryColor`, `required String primaryLabel`, `required String secondaryLabel`, `double height = 220`
- Hành vi: Hai đường cong nhẹ (`isCurved: true`, `preventCurveOverShooting: true`) không vượt âm dưới `0`, diện tích nền tint nhẹ `8%`, nhãn trục Y rút gọn, tooltip hiển thị đầy đủ VND nguyên.

---

## 6. Route Contracts (`lib/core/router/app_router.dart`)

Không thêm route mới; thay 2 màn hình placeholder trong `ShellRoute` (giữ nguyên 5 tab chuẩn của SpendWise):

| Constant (`AppRoutes`) | Path | Screen trước | Screen sau (`020`) |
| --- | --- | --- | --- |
| `AppRoutes.overview` | `/` | `HomePlaceholderScreen` | `DashboardScreen` |
| `AppRoutes.statistics` | `/statistics` | `HomePlaceholderScreen` | `AnalyticsScreen` |

**Điều hướng ra ngoài từ `020` (tái sử dụng routes `010`/`011`)**:
- Nhập nhanh giao dịch: `context.push(AppRoutes.transactionNew)`
- Xem tất cả giao dịch: `context.go(AppRoutes.transactions)`
- Chi tiết giao dịch (từ Giao dịch gần đây & Top 5): `context.push(AppRoutes.transactionDetailPath(tx.id))`
- Quản lý ví / Chạm thẻ ví: `context.push(AppRoutes.wallets)`
- Tạo ví đầu tiên (khi chưa có ví nào): `context.push(AppRoutes.walletNew)`

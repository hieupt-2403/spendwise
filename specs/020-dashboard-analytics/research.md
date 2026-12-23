# Research & Technical Decisions: `020-dashboard-analytics`

**Date**: 2026-12-23 | **Feature**: [spec.md](spec.md)

## 1. Thư viện biểu đồ: `fl_chart`

- **Decision**: Sử dụng duy nhất package **`fl_chart`** (đã được Team Lead duyệt trong `PROGRESS.md` và yêu cầu bài toán) để xây dựng Pie/Donut chart, grouped Bar chart và multi-series Line chart.
- **Rationale**:
  - Hỗ trợ đầy đủ cả Android và Web (Canvas/Flutter rendering thuần, không phụ thuộc WebView hay plugin native).
  - Tích hợp sẵn `PieTouchData`, `BarTouchData`, `LineTouchData` cho cả chạm (mobile) và hover/click (Web).
  - Tuân thủ Nguyên tắc III (Kiểm soát Dependency — 1 thư viện biểu đồ duy nhất).
- **Alternatives considered**:
  - `syncfusion_flutter_charts`: bị loại vì không nằm trong danh sách duyệt và ràng buộc license.
  - Tự vẽ bằng `CustomPainter`: tốn thời gian xử lý hit-testing, tooltip, animation và khó bảo trì so với `fl_chart`.

## 2. Lấy cơ cấu danh mục cho chế độ **Thu** trên Pie chart

- **Decision**: Mở rộng tối thiểu, tương thích ngược hoàn toàn module `011` thay vì viết lại logic tổng hợp giao dịch trong `020`:
  1. Thêm hàm thuần `aggregateCategoryTotalsByType(List<TransactionModel> items, {required TransactionType type})` trong `lib/features/transactions/domain/transaction_aggregator.dart` (từ chối `TransactionType.transfer` trả về list rỗng). Hàm `aggregateExpenseByCategory` cũ ủy quyền sang hàm này.
  2. Thêm `watchCategoryTotalsByType({required DateTime start, required DateTime end, required TransactionType type, Set<String> walletIds = const {}})` vào `TransactionRepository` & `DriftTransactionRepository`. Hàm `watchExpenseTotalsByCategory` cũ ủy quyền sang hàm này.
  3. Thêm `categoryIncomeTotalsProvider(DateRangeQuery)` vào `lib/features/transactions/presentation/providers/transaction_providers.dart`.
- **Rationale**: Đáp ứng đúng yêu cầu *"Không viết lại logic tổng hợp; nếu thiếu hàm thì bổ sung vào module 011 và ghi rõ trong plan"*, giữ nguyên kiểu trả về `CategoryExpenseTotal` (chứa `categoryId`, `totalAmount`, `transactionCount`) để tránh đổi tên breaking tới `021`.
- **Alternatives considered**:
  - Gọi `transactionsProvider(filter)` rồi tự cộng trong `020`: vi phạm nguyên tắc tái sử dụng hợp đồng `011`, trùng lặp logic tổng hợp và dễ lệch quy tắc loại trừ `transfer` / `deleted_at`.
  - Đổi tên `CategoryExpenseTotal` → `CategoryTotal`: gây breaking change cho `011` và `021`, không cần thiết ở thời điểm này.

## 3. Zero-fill các mốc thời gian trống & Quy tắc gom nhóm trục X

- **Decision**:
  - `011`'s `watchCashFlowBuckets` / `aggregateCashFlowBuckets` chỉ phát các bucket **có giao dịch**.
  - Ở `020`, `analytics_chart_mapper.dart` nhận trực tiếp `List<CashFlowBucket>` từ `cashFlowBucketsProvider` (không truy vấn raw transaction lại) và **lấp `0`** cho mọi mốc còn thiếu trong kỳ `AnalyticsPeriod`:
    - `Tuần`: Thứ 2 → Chủ nhật (`TimeGranularity.day`, 7 mốc `T2`–`CN`).
    - `Tháng`:
      - Bar chart: `TimeGranularity.week` (tất cả tuần giao với tháng, thường 4–6 mốc `Tuần 1`..`Tuần N` hoặc `dd/MM`).
      - Line chart: `TimeGranularity.day` (28–31 mốc ngày trong tháng, nhãn trục X giản lược mỗi 5 ngày để không đè chữ).
    - `Năm`: `TimeGranularity.month` (12 mốc `T1`–`T12`).
- **Rationale**: Tránh trục X bị nhảy cóc gây hiểu sai xu hướng dòng tiền, đồng thời tôn trọng ranh giới `011` (không thay đổi hành vi sẵn có của `aggregateCashFlowBuckets`).
- **Alternatives considered**:
  - Đổi `aggregateCashFlowBuckets` trong `011` để zero-fill: đòi hỏi thay đổi chữ ký truyền `start`/`end` và ảnh hưởng các test hiện có của `011`.

## 4. Tái sử dụng widget biểu đồ trong `lib/shared/widgets/`

- **Decision**: Đặt 3 widget biểu đồ trình bày thuần (chỉ phụ thuộc `fl_chart`, `AppSemanticColors`, `Theme`, `CurrencyFormatter`, **không** import feature `dashboard`/`analytics`) trong `lib/shared/widgets/`:
  - `app_pie_chart.dart` (`AppPieChart`, `AppPieChartSlice`)
  - `app_bar_chart.dart` (`AppBarChart`, `AppBarChartGroup`)
  - `app_line_chart.dart` (`AppLineChart`, `AppLineChartPoint`)
  Export qua `lib/shared/widgets/widgets.dart`.
- **Rationale**: Có thể tái sử dụng trực tiếp cho `021` (thống kê tiết kiệm/ngân sách) hoặc báo cáo mở rộng sau này; tập trung toàn bộ cấu hình màu/lưới/tooltip tuân thủ `MASTER.md` tại một nơi.

## 5. Ánh xạ màu danh mục Light/Dark không hardcode

- **Decision**: Tái sử dụng trực tiếp `ColorPicker.indexOfHex(category.colorHex)` sẵn có từ `lib/shared/widgets/color_picker.dart` kết hợp `AppSemanticColors.of(context).categoryColorAt(index)` để lấy sắc độ Light/Dark tương ứng trong palette 12 màu (`MASTER.md` mục 2.3). Nhóm gộp `"Khác (N danh mục)"` dùng chỉ số `11` (`cat12`).
- **Rationale**: Không trùng lặp logic ánh xạ HEX với `010`/`011`, đảm bảo đúng màu người dùng đã chọn và tự động đổi sang sắc độ Dark đạt WCAG AA, tuyệt đối không hardcode `Color(0xFF...)` trong `lib/features/`.

## 6. Định dạng tiền tệ trục Y & Bảo toàn độ chính xác VND

- **Decision**:
  - Mọi số liệu tài chính (KPI, tooltip, chú giải Pie chart, Top 5, Giao dịch gần đây) dùng `CurrencyFormatter.formatVnd(...)` (VND nguyên + `tabular figures` + dấu `+`/`-`).
  - Thêm helper thuần `CurrencyFormatter.formatCompactVnd(num amount)` vào `lib/core/utils/currency_formatter.dart` cho nhãn trục Y biểu đồ (`0`, `500k`, `1,2 tr`, `1,5 tỷ`), khớp quy định `MASTER.md` mục 3.3.
  - Tính `maxY` biểu đồ luôn `>= 1000` (hoặc bội số đẹp của `1, 2, 5 × 10^n`) để không bao giờ chia `0` hoặc `horizontalInterval == 0` khi tất cả giá trị bằng `0`.

## 7. Cấu trúc lưu trữ & Schema Drift

- **Decision**: Không thay đổi schema Drift (`schemaVersion` giữ nguyên `1`), không chạy `build_runner`. Trạng thái ẩn số dư (`privacyHiddenProvider`) và kỳ đang xem (`analyticsPeriodProvider`, `analyticsPieTypeProvider`) là Riverpod state thuần trong phiên làm việc.
- **Rationale**: Không phát sinh migration rủi ro cho nhánh tích hợp `dev` và hoàn toàn phù hợp phạm vi `020` (cài đặt lưu bền thuộc `022`).

# Interface & Provider Contracts: `011-transactions-search-filter`

Tài liệu này định nghĩa các contract công khai mà module **`020` (Dashboard / Biểu đồ của Kiên)**, **`021` (Ngân sách / Mục tiêu)** và **`022` (Chia tiền nhóm / Xuất file)** sẽ sử dụng **mà không phải sửa code của `011`**.

> **Quy ước bất biến**: Mọi giao dịch có `type == TransactionType.transfer` **KHÔNG ĐƯỢC tính** vào `totalIncome`, `totalExpense`, `netCashFlow`, `categoryExpenseTotals` hay `topExpenses`. Các giao dịch đã xóa mềm (`deleted_at != null`) luôn bị loại trừ.

---

## 1. Repository Contract (`lib/features/transactions/domain/transaction_repository.dart`)

```dart
abstract interface class TransactionRepository {
  /// Lấy 1 trang giao dịch khớp [filter] (phân trang `pageSize = 30`, mới nhất trước).
  Future<Result<TransactionPageResult>> getTransactionsPage({
    required TransactionFilter filter,
    int page = 0,
    int pageSize = TransactionConstraints.defaultPageSize,
    Map<String, String> categoryNamesById = const {},
  });

  /// Theo dõi danh sách giao dịch khớp [filter] (reactive khi DB thay đổi).
  Stream<List<TransactionModel>> watchTransactions(
    TransactionFilter filter, {
    int? limit,
    Map<String, String> categoryNamesById = const {},
  });

  /// Theo dõi chi tiết một giao dịch theo ID.
  Stream<TransactionModel?> watchTransactionById(String id);

  /// Tạo mới giao dịch Chi / Thu / Chuyển khoản (trong Drift transaction; tự lưu ví/danh mục gần nhất).
  Future<Result<TransactionModel>> createTransaction({
    required TransactionType type,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
    TransactionSource source = TransactionSource.manual,
    String? recurringRuleId,
  });

  /// Sửa giao dịch đã lưu (KHÓA cố định `type`; cập nhật trong Drift transaction).
  Future<Result<TransactionModel>> updateTransaction({
    required String id,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
  });

  /// Xóa mềm giao dịch (gồm cả chuyển khoản — hoàn lại số dư cả ví nguồn lẫn ví đích).
  Future<Result<void>> deleteTransaction(String id);

  /// Lấy ID ví và danh mục dùng gần nhất theo loại (từ `app_settings`).
  Future<LastUsedSelection?> getLastUsedSelection(TransactionType type);

  // ---- Aggregation / Reporting APIs cho 020, 021, 022 ----

  /// Tổng thu, tổng chi, số dư thu-chi và số lượng giao dịch trong `[start, end]`.
  Stream<TransactionSummary> watchSummary({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  });

  /// Tổng chi theo từng danh mục trong `[start, end]` (chỉ tính `expense`, giảm dần theo số tiền).
  Stream<List<CategoryExpenseTotal>> watchExpenseTotalsByCategory({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  });

  /// Tổng thu / chi gom theo ngày, tuần hoặc tháng trong `[start, end]` (phục vụ Bar/Line chart).
  Stream<List<CashFlowBucket>> watchCashFlowBuckets({
    required DateTime start,
    required DateTime end,
    required TimeGranularity granularity,
    Set<String> walletIds = const {},
  });

  /// Top N khoản chi lớn nhất trong `[start, end]` (chỉ tính `expense`).
  Stream<List<TransactionModel>> watchTopExpenses({
    required DateTime start,
    required DateTime end,
    int limit = 5,
    Set<String> walletIds = const {},
  });

  /// Danh sách N giao dịch gần nhất (mọi loại).
  Stream<List<TransactionModel>> watchRecentTransactions({int limit = 5});
}
```

---

## 2. Public Riverpod Providers (`lib/features/transactions/presentation/providers/transaction_providers.dart`)

### 2.1. CRUD, Search & Pagination Providers (`011`)

| Provider | Kiểu trả về | Mô tả |
| --- | --- | --- |
| `transactionRepositoryProvider` | `Provider<TransactionRepository>` | Cấp instance repository gắn `appDatabaseProvider` |
| `transactionFilterProvider` | `NotifierProvider<TransactionFilterNotifier, TransactionFilter>` | Bộ lọc hiện tại của tab Giao dịch (không lưu giữa các lần mở app) |
| `transactionsProvider` | `StreamProvider.family<List<TransactionModel>, TransactionFilter>` | Theo dõi danh sách giao dịch khớp `filter` |
| `pagedTransactionsProvider` | `AsyncNotifierProvider<PagedTransactionsNotifier, TransactionPageState>` | Danh sách phân trang `30` mục/lần, `loadMore()`, kèm `summary` toàn bộ kết quả lọc |
| `groupedTransactionsProvider` | `Provider<AsyncValue<List<TransactionDayGroup>>>` | Nhóm giao dịch theo ngày địa phương kèm tổng thu/chi mỗi ngày |
| `transactionByIdProvider` | `StreamProvider.family<TransactionModel?, String>` | Chi tiết một giao dịch |
| `transactionControllerProvider` | `AsyncNotifierProvider<TransactionController, void>` | Thực thi `create`, `update`, `delete`, trả về `Result<T>` |

### 2.2. Analytics & Reporting Providers (`020`, `021`, `022`)

Tham số dùng Value Object `Equatable`:
- `DateRangeQuery({required DateTime start, required DateTime end, Set<String> walletIds = const {}})`
- `CategoryDateRangeQuery({required String categoryId, required DateTime start, required DateTime end, Set<String> walletIds = const {}})`
- `CashFlowQuery({required DateTime start, required DateTime end, required TimeGranularity granularity, Set<String> walletIds = const {}})`
- `TopExpensesQuery({required DateTime start, required DateTime end, int limit = 5, Set<String> walletIds = const {}})`

| Provider | Kiểu trả về | Consumer chính |
| --- | --- | --- |
| `periodSummaryProvider(DateRangeQuery)` | `StreamProvider.family<TransactionSummary, DateRangeQuery>` | `020` KPI Thu / Chi / Thu-Chi; `022` báo cáo |
| `categoryExpenseTotalsProvider(DateRangeQuery)` | `StreamProvider.family<List<CategoryExpenseTotal>, DateRangeQuery>` | `020` Pie chart; `021` tổng hợp danh mục |
| `categoryExpenseTotalProvider(CategoryDateRangeQuery)` | `Provider.family<AsyncValue<int>, CategoryDateRangeQuery>` | `021` tính tiến độ & cảnh báo ngân sách `80% / 100%` (suy ra từ `categoryExpenseTotalsProvider`, tránh truy vấn SQL thừa) |
| `cashFlowBucketsProvider(CashFlowQuery)` | `StreamProvider.family<List<CashFlowBucket>, CashFlowQuery>` | `020` Bar / Line chart theo ngày/tuần/tháng |
| `topExpensesProvider(TopExpensesQuery)` | `StreamProvider.family<List<TransactionModel>, TopExpensesQuery>` | `020` Top N khoản chi lớn nhất |
| `recentTransactionsProvider(int limit)` | `StreamProvider.family<List<TransactionModel>, int>` | `020` Danh sách giao dịch gần đây trên Dashboard |

---

## 3. Shared Widget Contracts (`lib/shared/widgets/`)

Đặt tại `lib/shared/widgets/` để Kiên (`020`, `021`, `022`) tái sử dụng:

- **`AmountQuickAddBar`**: Hàng nút gợi ý cộng dồn số tiền (`+10.000`, `+50.000`, `+100.000`, `+500.000`), gọi callback `ValueChanged<int> onIncrement`.
- **`FilterChipBar`**: Hiển thị các chip bộ lọc đang áp dụng (`ActiveFilterChipItem` gồm `label` + `onRemove`) và nút `Xóa tất cả`.
- **`EntityPickerBottomSheet<T>`**: Bottom sheet / modal chọn một hoặc nhiều mục (ví, danh mục) có trạng thái rỗng/loading, dùng được cho cả `011` và `021` (chọn danh mục ngân sách).

---

## 4. Platform Contract (`lib/core/platform/camera_service.dart`)

```dart
enum ReceiptImageSource { camera, gallery }

abstract interface class CameraService {
  /// Giữ tương thích ngược chữ ký cũ.
  Future<Result<PickedReceiptImage>> pickReceiptImage();

  /// Chọn hoặc chụp ảnh hóa đơn (nén maxWidth/maxHeight = 1280, imageQuality = 80).
  Future<Result<PickedReceiptImage>> pickImage({
    ReceiptImageSource source = ReceiptImageSource.gallery,
  });

  /// Lưu ảnh hóa đơn: Mobile -> file qua `path_provider`; Web -> data URI (`<= 1.5 MB`).
  Future<Result<String>> saveReceiptImage(PickedReceiptImage image);

  /// Xóa file ảnh cục bộ khi thay ảnh mới hoặc gỡ ảnh (bọc `try/catch`, bỏ qua an toàn nếu không tồn tại hoặc là data URI).
  /// Lưu ý: khi soft delete giao dịch, GIỮ NGUYÊN file ảnh để tránh mất dữ liệu khi đồng bộ/khôi phục ở module `001`.
  Future<void> deleteReceiptImage(String? pathOrDataUri);
}
```

---

## 5. Route Contracts (`lib/core/router/routes.dart`)

| Constant | Path | Screen | Ghi chú |
| --- | --- | --- | --- |
| `AppRoutes.transactions` | `/transactions` | `TransactionsScreen` | Tab Giao dịch hiện có (giữ nguyên 5 tab) |
| `AppRoutes.transactionNew` | `/transactions/new` | `TransactionFormScreen` | Tạo Chi/Thu/Chuyển khoản (query `?type=...`) |
| `AppRoutes.transactionDetail` | `/transactions/:id` | `TransactionDetailScreen` | Xem đầy đủ, phóng to ảnh, Sửa / Xóa |
| `AppRoutes.transactionEdit` | `/transactions/:id/edit` | `TransactionFormScreen(transactionId: id)` | Sửa giao dịch (khóa loại) |

Helpers:
- `AppRoutes.transactionNewPath([String? type])`
- `AppRoutes.transactionDetailPath(String id) => '/transactions/$id';`
- `AppRoutes.transactionEditPath(String id) => '/transactions/$id/edit';`

import '../../../core/errors/result.dart';
import 'transaction_filter.dart';
import 'transaction_model.dart';

/// Contract repository cho module Giao dịch (`011`), dùng chung cho `020`, `021`, `022`.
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

  /// Tổng thu hoặc tổng chi theo từng danh mục trong `[start, end]`.
  /// Loại trừ giao dịch đã xóa mềm và `transfer`.
  Stream<List<CategoryExpenseTotal>> watchCategoryTotalsByType({
    required DateTime start,
    required DateTime end,
    required TransactionType type,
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

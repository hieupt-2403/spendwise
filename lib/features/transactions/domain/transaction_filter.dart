import 'package:equatable/equatable.dart';

import 'transaction_model.dart';

/// Lối tắt khoảng ngày cho bộ lọc giao dịch.
enum DateRangePreset {
  all('Tất cả'),
  today('Hôm nay'),
  last7Days('7 ngày qua'),
  thisMonth('Tháng này'),
  lastMonth('Tháng trước'),
  custom('Tùy chọn');

  const DateRangePreset(this.label);

  final String label;
}

/// Đơn vị gom nhóm biểu đồ dòng tiền (`020`).
enum TimeGranularity { day, week, month }

/// Bộ lọc bất biến cho danh sách & tìm kiếm giao dịch (không lưu giữa các lần mở app).
class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.keyword = '',
    this.datePreset = DateRangePreset.all,
    this.startDate,
    this.endDate,
    this.types = const {},
    this.walletIds = const {},
    this.categoryIds = const {},
    this.minAmount,
    this.maxAmount,
  });

  static const TransactionFilter empty = TransactionFilter();

  final String keyword;
  final DateRangePreset datePreset;
  final DateTime? startDate;
  final DateTime? endDate;
  final Set<TransactionType> types;
  final Set<String> walletIds;
  final Set<String> categoryIds;
  final int? minAmount;
  final int? maxAmount;

  bool get hasKeyword => keyword.trim().isNotEmpty;

  bool get hasDateFilter =>
      datePreset != DateRangePreset.all ||
      startDate != null ||
      endDate != null;

  bool get hasAmountFilter => minAmount != null || maxAmount != null;

  bool get isEmpty => !hasKeyword && !hasActiveFilters;

  bool get hasActiveFilters =>
      hasDateFilter ||
      types.isNotEmpty ||
      walletIds.isNotEmpty ||
      categoryIds.isNotEmpty ||
      hasAmountFilter;

  int get activeFilterCount {
    var count = 0;
    if (hasDateFilter) count++;
    if (types.isNotEmpty) count += types.length;
    if (walletIds.isNotEmpty) count += walletIds.length;
    if (categoryIds.isNotEmpty) count += categoryIds.length;
    if (hasAmountFilter) count++;
    return count;
  }

  TransactionFilter copyWith({
    String? keyword,
    DateRangePreset? datePreset,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    Set<TransactionType>? types,
    Set<String>? walletIds,
    Set<String>? categoryIds,
    int? minAmount,
    bool clearMinAmount = false,
    int? maxAmount,
    bool clearMaxAmount = false,
  }) {
    return TransactionFilter(
      keyword: keyword ?? this.keyword,
      datePreset: datePreset ?? this.datePreset,
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      types: types ?? this.types,
      walletIds: walletIds ?? this.walletIds,
      categoryIds: categoryIds ?? this.categoryIds,
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
    );
  }

  @override
  List<Object?> get props => [
        keyword,
        datePreset,
        startDate,
        endDate,
        types,
        walletIds,
        categoryIds,
        minAmount,
        maxAmount,
      ];
}

/// Tổng hợp thu / chi / số lượng (loại trừ chuyển khoản khỏi thu/chi).
class TransactionSummary extends Equatable {
  const TransactionSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.count,
  });

  static const TransactionSummary zero = TransactionSummary(
    totalIncome: 0,
    totalExpense: 0,
    count: 0,
  );

  final int totalIncome;
  final int totalExpense;
  final int count;

  int get netCashFlow => totalIncome - totalExpense;

  @override
  List<Object?> get props => [totalIncome, totalExpense, count];
}

/// Nhóm giao dịch theo ngày địa phương kèm tổng Thu / Chi của ngày đó.
class TransactionDayGroup extends Equatable {
  const TransactionDayGroup({
    required this.day,
    required this.totalIncome,
    required this.totalExpense,
    required this.transactions,
  });

  final DateTime day;
  final int totalIncome;
  final int totalExpense;
  final List<TransactionModel> transactions;

  @override
  List<Object?> get props => [day, totalIncome, totalExpense, transactions];
}

/// Kết quả trả về của một trang truy vấn giao dịch.
class TransactionPageResult extends Equatable {
  const TransactionPageResult({
    required this.items,
    required this.summary,
    required this.totalCount,
    required this.hasMore,
  });

  final List<TransactionModel> items;
  final TransactionSummary summary;
  final int totalCount;
  final bool hasMore;

  @override
  List<Object?> get props => [items, summary, totalCount, hasMore];
}

/// Trạng thái phân trang giữ bởi `PagedTransactionsNotifier`.
class TransactionPageState extends Equatable {
  const TransactionPageState({
    required this.items,
    required this.summary,
    required this.totalCount,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  static const TransactionPageState empty = TransactionPageState(
    items: [],
    summary: TransactionSummary.zero,
    totalCount: 0,
    hasMore: false,
  );

  final List<TransactionModel> items;
  final TransactionSummary summary;
  final int totalCount;
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreError;

  TransactionPageState copyWith({
    List<TransactionModel>? items,
    TransactionSummary? summary,
    int? totalCount,
    bool? hasMore,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return TransactionPageState(
      items: items ?? this.items,
      summary: summary ?? this.summary,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }

  @override
  List<Object?> get props => [
        items,
        summary,
        totalCount,
        hasMore,
        isLoadingMore,
        loadMoreError,
      ];
}

/// Tổng chi theo danh mục (dùng cho biểu đồ Pie & ngân sách `020`/`021`).
class CategoryExpenseTotal extends Equatable {
  const CategoryExpenseTotal({
    required this.categoryId,
    required this.totalAmount,
    required this.transactionCount,
  });

  final String categoryId;
  final int totalAmount;
  final int transactionCount;

  @override
  List<Object?> get props => [categoryId, totalAmount, transactionCount];
}

/// Điểm dữ liệu thu / chi theo ngày, tuần hoặc tháng cho biểu đồ Bar/Line (`020`).
class CashFlowBucket extends Equatable {
  const CashFlowBucket({
    required this.periodStart,
    required this.label,
    required this.totalIncome,
    required this.totalExpense,
  });

  final DateTime periodStart;
  final String label;
  final int totalIncome;
  final int totalExpense;

  @override
  List<Object?> get props => [periodStart, label, totalIncome, totalExpense];
}

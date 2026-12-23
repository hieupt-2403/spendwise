import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/result.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../data/drift_transaction_repository.dart';
import '../../domain/transaction_aggregator.dart';
import '../../domain/transaction_filter.dart';
import '../../domain/transaction_model.dart';
import '../../domain/transaction_repository.dart';

/// Provider repository giao dịch (dùng chung cho `011`, `020`, `021`, `022`).
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftTransactionRepository(
    db,
    currentUserIdGetter: () => ref.read(currentUserIdProvider),
  );
});

/// Bộ lọc hiện tại của tab Giao dịch (không lưu giữa các lần mở app).
class TransactionFilterNotifier extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => TransactionFilter.empty;

  void setFilter(TransactionFilter filter) => state = filter;

  void setKeyword(String keyword) {
    state = state.copyWith(keyword: keyword);
  }

  void clearAll() => state = TransactionFilter.empty;
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilter>(
  TransactionFilterNotifier.new,
);

/// Map `categoryId -> name` (kể cả đã lưu trữ) dùng cho tìm kiếm tiếng Việt không dấu.
Map<String, String> _categoryNamesFromRef(Ref ref) {
  final map = ref.watch(allCategoriesMapProvider).value ?? const {};
  return {
    for (final entry in map.entries) entry.key: entry.value.name,
  };
}

/// Theo dõi danh sách giao dịch khớp [filter] (reactive).
final transactionsProvider =
    StreamProvider.family<List<TransactionModel>, TransactionFilter>(
  (ref, filter) {
    final categoryNames = _categoryNamesFromRef(ref);
    return ref.watch(transactionRepositoryProvider).watchTransactions(
          filter,
          categoryNamesById: categoryNames,
        );
  },
);

/// Chi tiết một giao dịch theo ID.
final transactionByIdProvider =
    StreamProvider.family<TransactionModel?, String>((ref, id) {
  return ref.watch(transactionRepositoryProvider).watchTransactionById(id);
});

/// Danh sách giao dịch phân trang `30` mục/lần kèm summary toàn bộ tập lọc.
class PagedTransactionsNotifier extends AsyncNotifier<TransactionPageState> {
  int _currentPage = 0;

  @override
  Future<TransactionPageState> build() async {
    final filter = ref.watch(transactionFilterProvider);
    // Theo dõi stream để tự làm mới khi có giao dịch được thêm / sửa / xóa.
    ref.watch(transactionsProvider(filter));

    _currentPage = 0;
    final categoryNames = _categoryNamesFromRef(ref);
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.getTransactionsPage(
      filter: filter,
      page: 0,
      pageSize: TransactionConstraints.defaultPageSize,
      categoryNamesById: categoryNames,
    );

    return result.when(
      success: (page) => TransactionPageState(
        items: page.items,
        summary: page.summary,
        totalCount: page.totalCount,
        hasMore: page.hasMore,
      ),
      failure: (error) => throw error,
    );
  }

  /// Tải thêm trang kế tiếp (`pageSize = 30`).
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    final nextPage = _currentPage + 1;
    final filter = ref.read(transactionFilterProvider);
    final categoryNames = _categoryNamesFromRef(ref);
    final result = await ref.read(transactionRepositoryProvider).getTransactionsPage(
          filter: filter,
          page: nextPage,
          pageSize: TransactionConstraints.defaultPageSize,
          categoryNamesById: categoryNames,
        );

    result.when(
      success: (page) {
        _currentPage = nextPage;
        final existingIds = current.items.map((e) => e.id).toSet();
        final merged = [
          ...current.items,
          for (final item in page.items)
            if (!existingIds.contains(item.id)) item,
        ];
        state = AsyncData(
          TransactionPageState(
            items: merged,
            summary: page.summary,
            totalCount: page.totalCount,
            hasMore: page.hasMore,
          ),
        );
      },
      failure: (error) {
        state = AsyncData(
          current.copyWith(
            isLoadingMore: false,
            loadMoreError: error.message,
          ),
        );
      },
    );
  }

  /// Làm mới lại từ trang đầu tiên.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final pagedTransactionsProvider =
    AsyncNotifierProvider<PagedTransactionsNotifier, TransactionPageState>(
  PagedTransactionsNotifier.new,
);

/// Nhóm danh sách giao dịch hiện tại theo ngày địa phương kèm tổng thu/chi ngày.
final groupedTransactionsProvider =
    Provider<AsyncValue<List<TransactionDayGroup>>>((ref) {
  return ref
      .watch(pagedTransactionsProvider)
      .whenData((page) => groupTransactionsByLocalDay(page.items));
});

/// Controller thực thi create / update / delete và luôn trả về [Result].
class TransactionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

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
  }) async {
    state = const AsyncLoading();
    final result = await ref
        .read(transactionRepositoryProvider)
        .createTransaction(
          type: type,
          amount: amount,
          walletId: walletId,
          toWalletId: toWalletId,
          categoryId: categoryId,
          occurredAt: occurredAt,
          note: note,
          attachmentPath: attachmentPath,
          source: source,
          recurringRuleId: recurringRuleId,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<TransactionModel>> updateTransaction({
    required String id,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
  }) async {
    state = const AsyncLoading();
    final result = await ref
        .read(transactionRepositoryProvider)
        .updateTransaction(
          id: id,
          amount: amount,
          walletId: walletId,
          toWalletId: toWalletId,
          categoryId: categoryId,
          occurredAt: occurredAt,
          note: note,
          attachmentPath: attachmentPath,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> deleteTransaction(String id) async {
    state = const AsyncLoading();
    final result =
        await ref.read(transactionRepositoryProvider).deleteTransaction(id);
    state = const AsyncData(null);
    return result;
  }
}

final transactionControllerProvider =
    AsyncNotifierProvider<TransactionController, void>(
  TransactionController.new,
);

// ---- Value Objects & Analytics / Reporting Providers cho 020, 021, 022 ----

class DateRangeQuery extends Equatable {
  const DateRangeQuery({
    required this.start,
    required this.end,
    this.walletIds = const {},
  });

  final DateTime start;
  final DateTime end;
  final Set<String> walletIds;

  @override
  List<Object?> get props => [start, end, walletIds];
}

class CategoryDateRangeQuery extends Equatable {
  const CategoryDateRangeQuery({
    required this.categoryId,
    required this.start,
    required this.end,
    this.walletIds = const {},
  });

  final String categoryId;
  final DateTime start;
  final DateTime end;
  final Set<String> walletIds;

  @override
  List<Object?> get props => [categoryId, start, end, walletIds];
}

class CashFlowQuery extends Equatable {
  const CashFlowQuery({
    required this.start,
    required this.end,
    required this.granularity,
    this.walletIds = const {},
  });

  final DateTime start;
  final DateTime end;
  final TimeGranularity granularity;
  final Set<String> walletIds;

  @override
  List<Object?> get props => [start, end, granularity, walletIds];
}

class TopExpensesQuery extends Equatable {
  const TopExpensesQuery({
    required this.start,
    required this.end,
    this.limit = 5,
    this.walletIds = const {},
  });

  final DateTime start;
  final DateTime end;
  final int limit;
  final Set<String> walletIds;

  @override
  List<Object?> get props => [start, end, limit, walletIds];
}

/// Tổng thu, tổng chi, số dư thu-chi và số lượng trong `[start, end]`.
final periodSummaryProvider =
    StreamProvider.family<TransactionSummary, DateRangeQuery>((ref, query) {
  return ref.watch(transactionRepositoryProvider).watchSummary(
        start: query.start,
        end: query.end,
        walletIds: query.walletIds,
      );
});

/// Tổng chi theo từng danh mục trong `[start, end]`.
final categoryExpenseTotalsProvider =
    StreamProvider.family<List<CategoryExpenseTotal>, DateRangeQuery>(
  (ref, query) {
    return ref
        .watch(transactionRepositoryProvider)
        .watchExpenseTotalsByCategory(
          start: query.start,
          end: query.end,
          walletIds: query.walletIds,
        );
  },
);

/// Tổng thu theo từng danh mục trong `[start, end]` (dùng cho Pie chart `020`).
final categoryIncomeTotalsProvider =
    StreamProvider.family<List<CategoryExpenseTotal>, DateRangeQuery>(
  (ref, query) {
    return ref.watch(transactionRepositoryProvider).watchCategoryTotalsByType(
          start: query.start,
          end: query.end,
          type: TransactionType.income,
          walletIds: query.walletIds,
        );
  },
);

/// Tổng chi của **1 danh mục** trong khoảng ngày (suy ra từ [categoryExpenseTotalsProvider]),
/// dùng cho cảnh báo ngân sách `80% / 100%` ở module `021`.
final categoryExpenseTotalProvider =
    Provider.family<AsyncValue<int>, CategoryDateRangeQuery>((ref, query) {
  final totalsAsync = ref.watch(
    categoryExpenseTotalsProvider(
      DateRangeQuery(
        start: query.start,
        end: query.end,
        walletIds: query.walletIds,
      ),
    ),
  );
  return totalsAsync.whenData((list) {
    for (final item in list) {
      if (item.categoryId == query.categoryId) return item.totalAmount;
    }
    return 0;
  });
});

/// Tổng thu / chi gom theo ngày, tuần hoặc tháng trong `[start, end]`.
final cashFlowBucketsProvider =
    StreamProvider.family<List<CashFlowBucket>, CashFlowQuery>((ref, query) {
  return ref.watch(transactionRepositoryProvider).watchCashFlowBuckets(
        start: query.start,
        end: query.end,
        granularity: query.granularity,
        walletIds: query.walletIds,
      );
});

/// Top N khoản chi lớn nhất trong `[start, end]`.
final topExpensesProvider =
    StreamProvider.family<List<TransactionModel>, TopExpensesQuery>(
  (ref, query) {
    return ref.watch(transactionRepositoryProvider).watchTopExpenses(
          start: query.start,
          end: query.end,
          limit: query.limit,
          walletIds: query.walletIds,
        );
  },
);

/// Danh sách N giao dịch gần nhất (mọi loại).
final recentTransactionsProvider =
    StreamProvider.family<List<TransactionModel>, int>((ref, limit) {
  return ref
      .watch(transactionRepositoryProvider)
      .watchRecentTransactions(limit: limit);
});

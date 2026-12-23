import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/presentation/providers/category_providers.dart';
import '../../../transactions/domain/transaction_filter.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../domain/analytics_chart_mapper.dart';
import '../../domain/analytics_chart_models.dart';
import '../../domain/analytics_period.dart';

/// Quản lý kỳ thời gian thống kê (`Tuần`/`Tháng`/`Năm`, mặc định tháng hiện tại).
class AnalyticsPeriodNotifier extends Notifier<AnalyticsPeriod> {
  @override
  AnalyticsPeriod build() => AnalyticsPeriod.current(AnalyticsPeriodType.month);

  void setType(AnalyticsPeriodType type) {
    if (state.type == type) return;
    state = AnalyticsPeriod.current(type);
  }

  void goPrevious() {
    state = state.previous();
  }

  void goNext() {
    state = state.next();
  }
}

final analyticsPeriodProvider =
    NotifierProvider<AnalyticsPeriodNotifier, AnalyticsPeriod>(
  AnalyticsPeriodNotifier.new,
);

/// Loại cơ cấu đang xem trên Pie chart (`expense` mặc định / `income`).
class AnalyticsPieTypeNotifier extends Notifier<TransactionType> {
  @override
  TransactionType build() => TransactionType.expense;

  void setType(TransactionType type) {
    if (type == TransactionType.transfer || type == state) return;
    state = type;
  }
}

final analyticsPieTypeProvider =
    NotifierProvider<AnalyticsPieTypeNotifier, TransactionType>(
  AnalyticsPieTypeNotifier.new,
);

/// Lát cắt / dòng chú giải đang được chọn trên Pie chart (tự reset khi đổi kỳ hoặc Chi/Thu).
class AnalyticsSelectedSliceNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(analyticsPeriodProvider);
    ref.watch(analyticsPieTypeProvider);
    return null;
  }

  void select(String? sliceId) => state = sliceId;
}

final analyticsSelectedSliceIdProvider =
    NotifierProvider<AnalyticsSelectedSliceNotifier, String?>(
  AnalyticsSelectedSliceNotifier.new,
);

/// Tóm tắt Thu / Chi / Chênh lệch của kỳ đang chọn.
final analyticsSummaryProvider =
    Provider<AsyncValue<TransactionSummary>>((ref) {
  final period = ref.watch(analyticsPeriodProvider);
  return ref.watch(periodSummaryProvider(period.toDateRangeQuery()));
});

/// Dữ liệu Pie chart (đã gộp Top 5 + `"Khác (N danh mục)"` khi > 6 danh mục).
final analyticsPieDataProvider = Provider<AsyncValue<CategoryPieData>>((ref) {
  final period = ref.watch(analyticsPeriodProvider);
  final pieType = ref.watch(analyticsPieTypeProvider);
  final range = period.toDateRangeQuery();

  final totalsAsync = pieType == TransactionType.income
      ? ref.watch(categoryIncomeTotalsProvider(range))
      : ref.watch(categoryExpenseTotalsProvider(range));
  final categoriesAsync = ref.watch(allCategoriesMapProvider);

  if (totalsAsync.hasError) {
    return AsyncError(totalsAsync.error!, totalsAsync.stackTrace!);
  }
  if (categoriesAsync.hasError) {
    return AsyncError(categoriesAsync.error!, categoriesAsync.stackTrace!);
  }
  if (!totalsAsync.hasValue || !categoriesAsync.hasValue) {
    return const AsyncLoading();
  }

  return AsyncData(
    buildCategoryPieData(
      type: pieType,
      totals: totalsAsync.value!,
      categoriesById: categoriesAsync.value!,
    ),
  );
});

/// Dữ liệu Bar chart (đã zero-fill).
final analyticsBarSeriesProvider =
    Provider<AsyncValue<List<ChartSeriesPoint>>>((ref) {
  final period = ref.watch(analyticsPeriodProvider);
  final query = period.toBarCashFlowQuery();
  return ref.watch(cashFlowBucketsProvider(query)).whenData(
        (buckets) => fillCashFlowSeries(
          period: period,
          granularity: query.granularity,
          buckets: buckets,
        ),
      );
});

/// Dữ liệu Line chart (đã zero-fill).
final analyticsLineSeriesProvider =
    Provider<AsyncValue<List<ChartSeriesPoint>>>((ref) {
  final period = ref.watch(analyticsPeriodProvider);
  final query = period.toLineCashFlowQuery();
  return ref.watch(cashFlowBucketsProvider(query)).whenData(
        (buckets) => fillCashFlowSeries(
          period: period,
          granularity: query.granularity,
          buckets: buckets,
        ),
      );
});

/// Top 5 khoản chi lớn nhất của kỳ đang chọn.
final analyticsTopExpensesProvider =
    Provider<AsyncValue<List<TransactionModel>>>((ref) {
  final period = ref.watch(analyticsPeriodProvider);
  return ref.watch(
    topExpensesProvider(
      TopExpensesQuery(start: period.start, end: period.end, limit: 5),
    ),
  );
});

import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../categories/domain/category_model.dart';
import '../../transactions/domain/transaction_filter.dart';
import '../../transactions/domain/transaction_model.dart';
import 'analytics_chart_models.dart';
import 'analytics_period.dart';

const int _maxDirectPieSlicesWhenGrouped = 5;
const int _pieGroupingThreshold = 6;
const List<String> _weekdayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

/// Chuẩn hóa dữ liệu Pie chart từ tổng danh mục (`011`) và map danh mục (`010`).
///
/// - Nếu có `<= 6` danh mục: giữ nguyên toàn bộ trên Pie chart.
/// - Nếu có `> 6` danh mục: giữ Top 5 danh mục lớn nhất và gộp phần còn lại
///   thành `"Khác (N danh mục)"` (màu `cat12`). Phần `legendItems` luôn giữ đủ.
CategoryPieData buildCategoryPieData({
  required TransactionType type,
  required List<CategoryExpenseTotal> totals,
  required Map<String, CategoryModel> categoriesById,
}) {
  final positiveTotals = totals.where((t) => t.totalAmount > 0).toList()
    ..sort((a, b) {
      final cmp = b.totalAmount.compareTo(a.totalAmount);
      if (cmp != 0) return cmp;
      return a.categoryId.compareTo(b.categoryId);
    });

  final grandTotal =
      positiveTotals.fold<int>(0, (sum, item) => sum + item.totalAmount);

  if (positiveTotals.isEmpty || grandTotal <= 0) {
    return CategoryPieData(
      type: type,
      totalAmount: 0,
      chartSlices: const [],
      legendItems: const [],
    );
  }

  final legendItems = <CategoryPieSlice>[];
  for (var i = 0; i < positiveTotals.length; i++) {
    final item = positiveTotals[i];
    final cat = categoriesById[item.categoryId];
    legendItems.add(
      CategoryPieSlice(
        id: item.categoryId,
        label: cat?.name ?? 'Khác',
        amount: item.totalAmount,
        percentage: (item.totalAmount / grandTotal) * 100.0,
        transactionCount: item.transactionCount,
        colorHex: cat?.colorHex,
        paletteIndex: i % 12,
        iconKey: cat?.iconKey,
      ),
    );
  }

  if (legendItems.length <= _pieGroupingThreshold) {
    return CategoryPieData(
      type: type,
      totalAmount: grandTotal,
      chartSlices: legendItems,
      legendItems: legendItems,
    );
  }

  final top5 = legendItems.take(_maxDirectPieSlicesWhenGrouped).toList();
  final rest = legendItems.skip(_maxDirectPieSlicesWhenGrouped).toList();
  final otherAmount = rest.fold<int>(0, (sum, s) => sum + s.amount);
  final otherCount = rest.fold<int>(0, (sum, s) => sum + s.transactionCount);

  final otherSlice = CategoryPieSlice(
    id: CategoryPieSlice.otherGroupId,
    label: 'Khác (${rest.length} danh mục)',
    amount: otherAmount,
    percentage: (otherAmount / grandTotal) * 100.0,
    transactionCount: otherCount,
    colorHex: null,
    paletteIndex: CategoryPieSlice.otherPaletteIndex,
    iconKey: null,
    isOtherGroup: true,
  );

  return CategoryPieData(
    type: type,
    totalAmount: grandTotal,
    chartSlices: [...top5, otherSlice],
    legendItems: legendItems,
  );
}

/// Định dạng phần trăm Pie chart theo quy chuẩn tiếng Việt.
String formatPiePercentage(double percentage) {
  if (percentage > 0 && percentage < 0.1) {
    return '<0,1%';
  }
  return '${percentage.toStringAsFixed(1).replaceAll('.', ',')}%';
}

/// Lấp `0` cho mọi mốc thời gian còn thiếu trong [period] để trục X liên tục.
List<ChartSeriesPoint> fillCashFlowSeries({
  required AnalyticsPeriod period,
  required TimeGranularity granularity,
  required List<CashFlowBucket> buckets,
}) {
  final lookup = <DateTime, ({int income, int expense})>{};
  for (final bucket in buckets) {
    final local = bucket.periodStart.toLocal();
    final key = switch (granularity) {
      TimeGranularity.day => DateTime(local.year, local.month, local.day),
      TimeGranularity.week => DateTime(
          local.year,
          local.month,
          local.day - (local.weekday - DateTime.monday),
        ),
      TimeGranularity.month => DateTime(local.year, local.month, 1),
    };
    final prev = lookup[key] ?? (income: 0, expense: 0);
    lookup[key] = (
      income: prev.income + bucket.totalIncome,
      expense: prev.expense + bucket.totalExpense,
    );
  }

  final points = <ChartSeriesPoint>[];
  switch (period.type) {
    case AnalyticsPeriodType.week:
      for (var i = 0; i < 7; i++) {
        final day = DateTime(
          period.start.year,
          period.start.month,
          period.start.day + i,
        );
        final data = lookup[day] ?? (income: 0, expense: 0);
        points.add(
          ChartSeriesPoint(
            periodStart: day,
            axisLabel: _weekdayLabels[day.weekday - 1],
            tooltipLabel:
                '${_weekdayLabels[day.weekday - 1]}, ${DateFormat('dd/MM/yyyy', 'vi_VN').format(day)}',
            income: data.income,
            expense: data.expense,
          ),
        );
      }

    case AnalyticsPeriodType.month:
      if (granularity == TimeGranularity.week) {
        final firstMonday = DateTime(
          period.start.year,
          period.start.month,
          period.start.day - (period.start.weekday - DateTime.monday),
        );
        var weekIndex = 1;
        var cursor = firstMonday;
        while (!cursor.isAfter(period.end)) {
          final weekEnd = DateTime(cursor.year, cursor.month, cursor.day + 6);
          final data = lookup[cursor] ?? (income: 0, expense: 0);
          points.add(
            ChartSeriesPoint(
              periodStart: cursor,
              axisLabel: 'Tuần $weekIndex',
              tooltipLabel:
                  '${DateFormat('dd/MM', 'vi_VN').format(cursor)}–${DateFormat('dd/MM', 'vi_VN').format(weekEnd)}',
              income: data.income,
              expense: data.expense,
            ),
          );
          weekIndex++;
          cursor = DateTime(cursor.year, cursor.month, cursor.day + 7);
        }
      } else {
        final daysInMonth = period.end.day;
        for (var d = 1; d <= daysInMonth; d++) {
          final day = DateTime(period.start.year, period.start.month, d);
          final data = lookup[day] ?? (income: 0, expense: 0);
          final showLabel = d == 1 || d % 5 == 0 || d == daysInMonth;
          points.add(
            ChartSeriesPoint(
              periodStart: day,
              axisLabel: d.toString().padLeft(2, '0'),
              tooltipLabel: DateFormat('dd/MM/yyyy', 'vi_VN').format(day),
              income: data.income,
              expense: data.expense,
              showAxisLabel: showLabel,
            ),
          );
        }
      }

    case AnalyticsPeriodType.year:
      for (var m = 1; m <= 12; m++) {
        final monthStart = DateTime(period.start.year, m, 1);
        final data = lookup[monthStart] ?? (income: 0, expense: 0);
        points.add(
          ChartSeriesPoint(
            periodStart: monthStart,
            axisLabel: 'T$m',
            tooltipLabel:
                'Tháng ${m.toString().padLeft(2, '0')}/${period.start.year}',
            income: data.income,
            expense: data.expense,
          ),
        );
      }
  }

  return points;
}

/// Tính `maxY` đẹp và luôn dương (`>= 1000`) cho trục Y biểu đồ (bội số `1, 2, 5 × 10^n`).
double computeNiceAxisMax(int maxValue) {
  if (maxValue <= 0) return 1000.0;
  final raw = maxValue.toDouble();
  final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final normalized = raw / magnitude;

  double niceFactor;
  if (normalized <= 1.0) {
    niceFactor = 1.0;
  } else if (normalized <= 2.0) {
    niceFactor = 2.0;
  } else if (normalized <= 5.0) {
    niceFactor = 5.0;
  } else {
    niceFactor = 10.0;
  }

  final nice = niceFactor * magnitude;
  return nice < 1000.0 ? 1000.0 : nice;
}

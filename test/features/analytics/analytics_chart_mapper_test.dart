import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spendwise/features/analytics/domain/analytics_chart_mapper.dart';
import 'package:spendwise/features/analytics/domain/analytics_chart_models.dart';
import 'package:spendwise/features/analytics/domain/analytics_period.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

  final now = DateTime(2026, 12, 23);

  CategoryModel cat(String id, String name, {String colorHex = '#C2410C'}) {
    return CategoryModel(
      id: id,
      userId: null,
      name: name,
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorHex: colorHex,
      isDefault: false,
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('buildCategoryPieData', () {
    test('giữ nguyên tất cả lát khi có <= 6 danh mục', () {
      final totals = [
        for (var i = 1; i <= 6; i++)
          CategoryExpenseTotal(
            categoryId: 'c$i',
            totalAmount: i * 100000,
            transactionCount: 1,
          ),
      ];
      final map = {for (var i = 1; i <= 6; i++) 'c$i': cat('c$i', 'DM $i')};

      final data = buildCategoryPieData(
        type: TransactionType.expense,
        totals: totals,
        categoriesById: map,
      );

      expect(data.totalAmount, 2100000);
      expect(data.chartSlices.length, 6);
      expect(data.legendItems.length, 6);
      expect(data.chartSlices.first.id, 'c6');
      expect(data.chartSlices.any((s) => s.isOtherGroup), isFalse);
    });

    test('gộp Top 5 + "Khác (N danh mục)" khi > 6 danh mục, legend vẫn đủ', () {
      final totals = [
        for (var i = 1; i <= 7; i++)
          CategoryExpenseTotal(
            categoryId: 'c$i',
            totalAmount: i * 100000,
            transactionCount: 1,
          ),
      ];
      final map = {for (var i = 1; i <= 7; i++) 'c$i': cat('c$i', 'DM $i')};

      final data = buildCategoryPieData(
        type: TransactionType.expense,
        totals: totals,
        categoriesById: map,
      );

      expect(data.chartSlices.length, 6);
      expect(data.legendItems.length, 7);
      expect(data.chartSlices.last.isOtherGroup, isTrue);
      expect(data.chartSlices.last.label, 'Khác (2 danh mục)');
      expect(data.chartSlices.last.amount, 300000);
      expect(data.chartSlices.last.paletteIndex, CategoryPieSlice.otherPaletteIndex);
    });
  });

  group('formatPiePercentage', () {
    test('định dạng đúng phần trăm nhỏ và chuẩn tiếng Việt', () {
      expect(formatPiePercentage(0.05), '<0,1%');
      expect(formatPiePercentage(33.333), '33,3%');
      expect(formatPiePercentage(50.0), '50,0%');
    });
  });

  group('fillCashFlowSeries', () {
    test('Tuần điền đủ 7 ngày T2–CN với mốc trống = 0', () {
      final week = AnalyticsPeriod.current(
        AnalyticsPeriodType.week,
        now: DateTime(2026, 12, 23),
      );
      final buckets = [
        CashFlowBucket(
          periodStart: DateTime(2026, 12, 21), // T2
          label: '21/12',
          totalIncome: 500000,
          totalExpense: 100000,
        ),
        CashFlowBucket(
          periodStart: DateTime(2026, 12, 25), // T6
          label: '25/12',
          totalIncome: 0,
          totalExpense: 200000,
        ),
      ];

      final series = fillCashFlowSeries(
        period: week,
        granularity: TimeGranularity.day,
        buckets: buckets,
      );

      expect(series.length, 7);
      expect(series.first.axisLabel, 'T2');
      expect(series.first.income, 500000);
      expect(series[1].income, 0);
      expect(series[1].expense, 0);
      expect(series[4].axisLabel, 'T6');
      expect(series[4].expense, 200000);
      expect(series.last.axisLabel, 'CN');
    });

    test('Năm điền đủ 12 tháng T1–T12', () {
      final year = AnalyticsPeriod.current(
        AnalyticsPeriodType.year,
        now: DateTime(2026, 12, 23),
      );
      final series = fillCashFlowSeries(
        period: year,
        granularity: TimeGranularity.month,
        buckets: const [],
      );
      expect(series.length, 12);
      expect(series.first.axisLabel, 'T1');
      expect(series.last.axisLabel, 'T12');
    });

    test('Tháng (line theo ngày) điền đủ số ngày trong tháng', () {
      final febLeap = AnalyticsPeriod.current(
        AnalyticsPeriodType.month,
        now: DateTime(2024, 2, 10),
      );
      final series = fillCashFlowSeries(
        period: febLeap,
        granularity: TimeGranularity.day,
        buckets: const [],
      );
      expect(series.length, 29);
    });
  });

  group('computeNiceAxisMax', () {
    test('luôn trả giá trị dương >= 1000 và làm tròn đẹp', () {
      expect(computeNiceAxisMax(0), 1000.0);
      expect(computeNiceAxisMax(500), 1000.0);
      expect(computeNiceAxisMax(1200000), 2000000.0);
      expect(computeNiceAxisMax(3500000), 5000000.0);
      expect(computeNiceAxisMax(1500000000), 2000000000.0);
    });
  });
}

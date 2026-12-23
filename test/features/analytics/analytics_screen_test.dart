import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/analytics/domain/analytics_chart_models.dart';
import 'package:spendwise/features/analytics/presentation/providers/analytics_providers.dart';
import 'package:spendwise/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN');
  });

  final now = DateTime(2026, 12, 23, 10, 0);

  CategoryModel category(String id, String name) => CategoryModel(
        id: id,
        userId: null,
        name: name,
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorHex: '#C2410C',
        isDefault: true,
        isArchived: false,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );

  Widget buildApp({
    required TransactionSummary summary,
    required CategoryPieData pieData,
    List<ChartSeriesPoint> points = const [],
    List<TransactionModel> topExpenses = const [],
    List<CategoryModel> categories = const [],
  }) {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: [
        categoriesProvider.overrideWith((_) => Stream.value(categories)),
        archivedCategoriesProvider.overrideWith((_) => Stream.value(const [])),
        analyticsSummaryProvider.overrideWithValue(AsyncData(summary)),
        analyticsPieDataProvider.overrideWithValue(AsyncData(pieData)),
        analyticsBarSeriesProvider.overrideWithValue(AsyncData(points)),
        analyticsLineSeriesProvider.overrideWithValue(AsyncData(points)),
        analyticsTopExpensesProvider.overrideWithValue(AsyncData(topExpenses)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: AnalyticsScreen()),
      ),
    );
  }

  testWidgets('hiển thị trạng thái rỗng khi kỳ chưa có dữ liệu thu/chi', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildApp(
        summary: TransactionSummary.zero,
        pieData: const CategoryPieData(
          type: TransactionType.expense,
          totalAmount: 0,
          chartSlices: [],
          legendItems: [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chưa có dữ liệu thu/chi trong kỳ'), findsOneWidget);
    expect(find.text('Tháng'), findsOneWidget);
    expect(find.text('Tuần'), findsOneWidget);
    expect(find.text('Năm'), findsOneWidget);
  });

  testWidgets('hiển thị đầy đủ Pie, Bar, Line và Top 5 khoản chi', (
    tester,
  ) async {
    final slice = const CategoryPieSlice(
      id: 'c1',
      label: 'Ăn uống',
      amount: 1000000,
      percentage: 100.0,
      transactionCount: 1,
      colorHex: '#C2410C',
      paletteIndex: 0,
    );
    final points = [
      ChartSeriesPoint(
        periodStart: DateTime(2026, 12, 1),
        axisLabel: 'Tuần 1',
        tooltipLabel: '01/12–07/12',
        income: 5000000,
        expense: 1000000,
      ),
    ];

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      buildApp(
        summary: const TransactionSummary(
          totalIncome: 5000000,
          totalExpense: 1000000,
          count: 2,
        ),
        pieData: CategoryPieData(
          type: TransactionType.expense,
          totalAmount: 1000000,
          chartSlices: [slice],
          legendItems: [slice],
        ),
        points: points,
        topExpenses: [
          TransactionModel(
            id: 'tx1',
            type: TransactionType.expense,
            amount: 1000000,
            walletId: 'w1',
            categoryId: 'c1',
            note: 'Tiệc nhóm',
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        categories: [category('c1', 'Ăn uống')],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cơ cấu theo danh mục'), findsOneWidget);
    expect(find.text('Thu và Chi'), findsOneWidget);
    expect(find.text('Xu hướng dòng tiền'), findsOneWidget);
    expect(find.text('Top 5 khoản chi lớn nhất'), findsOneWidget);
    expect(find.text('Ăn uống'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

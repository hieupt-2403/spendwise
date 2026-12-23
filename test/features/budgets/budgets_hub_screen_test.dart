import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/budgets/domain/budget_model.dart';
import 'package:spendwise/features/budgets/presentation/providers/budget_providers.dart';
import 'package:spendwise/features/budgets/presentation/screens/budgets_hub_screen.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/goals/domain/goal_model.dart';
import 'package:spendwise/features/goals/presentation/providers/goal_providers.dart';
import 'package:spendwise/features/goals/presentation/screens/goal_detail_screen.dart';
import 'package:spendwise/features/wallets/presentation/providers/wallet_providers.dart';
import 'package:spendwise/shared/widgets/app_progress_bar.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN');
  });

  final now = DateTime(2026, 12, 23);

  testWidgets('BudgetsHubScreen chuyển đổi giữa Ngân sách và Mục tiêu', (
    tester,
  ) async {
    final category = CategoryModel(
      id: 'c1',
      userId: null,
      name: 'Ăn uống',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorHex: '#C2410C',
      isDefault: true,
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
    final budget = BudgetModel(
      id: 'b1',
      categoryId: 'c1',
      amountLimit: 1000000,
      startMonth: DateTime(2026, 12, 1),
      createdAt: now,
      updatedAt: now,
    );
    final goal = SavingGoalModel(
      id: 'g1',
      name: 'Du lịch Đà Lạt',
      targetAmount: 5000000,
      currentAmount: 5000000,
      iconKey: 'savings',
      colorHex: '#0F766E',
      isCompleted: true,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((_) => Stream.value([category])),
          archivedCategoriesProvider.overrideWith((_) => Stream.value(const [])),
          budgetsWithProgressProvider.overrideWithValue(
            AsyncData([
              BudgetWithProgress(
                budget: budget,
                spentAmount: 850000,
                progress: 0.85,
                remainingAmount: 150000,
                status: BudgetProgressStatus.warning,
              ),
            ]),
          ),
          goalsProvider.overrideWith((_) => Stream.value([goal])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const BudgetsHubScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ăn uống'), findsOneWidget);
    expect(find.text('Sắp chạm hạn mức'), findsOneWidget);

    await tester.tap(find.text('Mục tiêu'));
    await tester.pumpAndSettle();

    expect(find.text('Du lịch Đà Lạt'), findsOneWidget);
    expect(find.text('Đã hoàn thành'), findsOneWidget);
  });

  testWidgets('GoalDetailScreen hiển thị badge hoàn thành và lịch sử nạp', (
    tester,
  ) async {
    final goal = SavingGoalModel(
      id: 'g1',
      name: 'Mua laptop',
      targetAmount: 20000000,
      currentAmount: 20000000,
      iconKey: 'savings',
      colorHex: '#0F766E',
      isCompleted: true,
      createdAt: now,
      updatedAt: now,
    );
    final contribution = SavingGoalContributionModel(
      id: 'ct1',
      goalId: 'g1',
      amount: 20000000,
      contributedAt: now,
      note: 'Tiết kiệm tháng 12',
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          goalByIdProvider('g1').overrideWith((_) => Stream.value(goal)),
          goalContributionsProvider('g1')
              .overrideWith((_) => Stream.value([contribution])),
          walletsProvider.overrideWith((_) => Stream.value(const [])),
          archivedWalletsProvider.overrideWith((_) => Stream.value(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const GoalDetailScreen(goalId: 'g1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mua laptop'), findsOneWidget);
    expect(find.text('Đã hoàn thành'), findsOneWidget);
    expect(find.text('+20.000.000\u00A0₫'), findsOneWidget);
  });
}

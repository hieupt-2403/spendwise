import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/result.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../data/drift_budget_repository.dart';
import '../../domain/budget_model.dart';
import '../../domain/budget_progress_calculator.dart';
import '../../domain/budget_repository.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftBudgetRepository(db);
});

/// Tháng đang xem trên phân mục Ngân sách (luôn chuẩn hóa về ngày `01`).
class SelectedBudgetMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now().toLocal();
    return DateTime(now.year, now.month, 1);
  }

  void goPreviousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void goNextMonth() {
    state = DateTime(state.year, state.month + 1, 1);
  }
}

final selectedBudgetMonthProvider =
    NotifierProvider<SelectedBudgetMonthNotifier, DateTime>(
  SelectedBudgetMonthNotifier.new,
);

final budgetsForMonthProvider =
    StreamProvider.family<List<BudgetModel>, DateTime>((ref, monthStart) {
  return ref.watch(budgetRepositoryProvider).watchBudgetsForMonth(monthStart);
});

/// Kết hợp danh sách ngân sách tháng với tổng chi từng danh mục từ `011`.
final budgetsWithProgressProvider =
    Provider<AsyncValue<List<BudgetWithProgress>>>((ref) {
  final month = ref.watch(selectedBudgetMonthProvider);
  final budgetsAsync = ref.watch(budgetsForMonthProvider(month));
  final range = DateRangeQuery(
    start: DateTime(month.year, month.month, 1),
    end: DateTime(month.year, month.month + 1, 0, 23, 59, 59, 999),
  );
  final expenseTotalsAsync = ref.watch(categoryExpenseTotalsProvider(range));

  if (budgetsAsync.hasError) {
    return AsyncError(budgetsAsync.error!, budgetsAsync.stackTrace!);
  }
  if (expenseTotalsAsync.hasError) {
    return AsyncError(
      expenseTotalsAsync.error!,
      expenseTotalsAsync.stackTrace!,
    );
  }
  if (!budgetsAsync.hasValue || !expenseTotalsAsync.hasValue) {
    return const AsyncLoading();
  }

  final spentByCategory = <String, int>{
    for (final item in expenseTotalsAsync.value!)
      item.categoryId: item.totalAmount,
  };

  final result = [
    for (final budget in budgetsAsync.value!)
      calculateBudgetProgress(
        budget: budget,
        spentAmount: spentByCategory[budget.categoryId] ?? 0,
      ),
  ];

  return AsyncData(result);
});

class BudgetController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<Result<BudgetModel>> createBudget({
    required String categoryId,
    required int amountLimit,
    required DateTime month,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(budgetRepositoryProvider).createBudget(
          categoryId: categoryId,
          amountLimit: amountLimit,
          month: month,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<BudgetModel>> updateBudget({
    required String id,
    required int amountLimit,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(budgetRepositoryProvider).updateBudget(
          id: id,
          amountLimit: amountLimit,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> deleteBudget(String id) async {
    state = const AsyncLoading();
    final result = await ref.read(budgetRepositoryProvider).deleteBudget(id);
    state = const AsyncData(null);
    return result;
  }
}

final budgetControllerProvider = AsyncNotifierProvider<BudgetController, void>(
  BudgetController.new,
);

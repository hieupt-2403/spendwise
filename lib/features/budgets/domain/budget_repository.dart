import '../../../core/errors/result.dart';
import 'budget_model.dart';

/// Contract repository cho Ngân sách (`021`).
abstract interface class BudgetRepository {
  Stream<List<BudgetModel>> watchBudgetsForMonth(DateTime monthStart);

  Stream<BudgetModel?> watchBudgetById(String id);

  Future<Result<BudgetModel>> createBudget({
    required String categoryId,
    required int amountLimit,
    required DateTime month,
  });

  Future<Result<BudgetModel>> updateBudget({
    required String id,
    required int amountLimit,
  });

  Future<Result<void>> deleteBudget(String id);
}

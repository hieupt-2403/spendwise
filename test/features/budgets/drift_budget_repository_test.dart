import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/budgets/data/drift_budget_repository.dart';
import 'package:spendwise/features/budgets/domain/budget_progress_calculator.dart';
import 'package:spendwise/features/categories/data/drift_category_repository.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/shared/widgets/app_progress_bar.dart';

void main() {
  late AppDatabase db;
  late DriftBudgetRepository budgetRepo;
  late DriftCategoryRepository categoryRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    budgetRepo = DriftBudgetRepository(db);
    categoryRepo = DriftCategoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('tạo, chặn trùng danh mục+tháng, sửa hạn mức và xóa mềm ngân sách',
      () async {
    final expenseCats = await categoryRepo
        .watchActiveCategories(type: CategoryType.expense)
        .first;
    final catId = expenseCats.first.id;
    final month = DateTime(2026, 12, 15);

    // Chặn hạn mức <= 0
    final invalid = await budgetRepo.createBudget(
      categoryId: catId,
      amountLimit: 0,
      month: month,
    );
    expect(invalid.isFailure, isTrue);

    // Tạo hợp lệ
    final created = await budgetRepo.createBudget(
      categoryId: catId,
      amountLimit: 1000000,
      month: month,
    );
    expect(created.isSuccess, isTrue);
    final budget = created.dataOrNull!;

    // Chặn tạo trùng danh mục trong cùng tháng
    final duplicate = await budgetRepo.createBudget(
      categoryId: catId,
      amountLimit: 2000000,
      month: DateTime(2026, 12, 1),
    );
    expect(duplicate.isFailure, isTrue);

    // Tính tiến độ các mốc < 80%, 80%, >= 100%
    final safe = calculateBudgetProgress(budget: budget, spentAmount: 700000);
    expect(safe.status, BudgetProgressStatus.safe);
    expect(safe.remainingAmount, 300000);

    final warn = calculateBudgetProgress(budget: budget, spentAmount: 850000);
    expect(warn.status, BudgetProgressStatus.warning);

    final exceeded =
        calculateBudgetProgress(budget: budget, spentAmount: 1200000);
    expect(exceeded.status, BudgetProgressStatus.exceeded);
    expect(exceeded.remainingAmount, -200000);

    // Sửa hạn mức
    final updated = await budgetRepo.updateBudget(
      id: budget.id,
      amountLimit: 1500000,
    );
    expect(updated.dataOrNull!.amountLimit, 1500000);

    // Xóa mềm -> cho phép tạo lại
    final deleted = await budgetRepo.deleteBudget(budget.id);
    expect(deleted.isSuccess, isTrue);
    final listAfterDelete =
        await budgetRepo.watchBudgetsForMonth(DateTime(2026, 12, 1)).first;
    expect(listAfterDelete, isEmpty);
  });
}

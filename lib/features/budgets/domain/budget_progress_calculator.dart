import '../../../shared/widgets/app_progress_bar.dart';
import 'budget_model.dart';

/// Tính tiến độ và trạng thái cảnh báo (`< 80%`, `80%–<100%`, `>= 100%`).
BudgetWithProgress calculateBudgetProgress({
  required BudgetModel budget,
  required int spentAmount,
}) {
  final safeSpent = spentAmount < 0 ? 0 : spentAmount;
  final limit = budget.amountLimit;
  final progress = limit <= 0 ? 0.0 : safeSpent / limit;
  final remaining = limit - safeSpent;
  final status = AppProgressBar.statusFor(progress);

  return BudgetWithProgress(
    budget: budget,
    spentAmount: safeSpent,
    progress: progress,
    remainingAmount: remaining,
    status: status,
  );
}

import '../../../core/errors/result.dart';
import 'goal_model.dart';

/// Contract repository cho Mục tiêu tiết kiệm (`021`).
abstract interface class GoalRepository {
  Stream<List<SavingGoalModel>> watchGoals();

  Stream<SavingGoalModel?> watchGoalById(String id);

  Stream<List<SavingGoalContributionModel>> watchContributions(String goalId);

  Future<Result<SavingGoalModel>> createGoal({
    required String name,
    required int targetAmount,
    DateTime? targetDate,
    required String iconKey,
    required String colorHex,
  });

  Future<Result<SavingGoalModel>> updateGoal({
    required String id,
    required String name,
    required int targetAmount,
    DateTime? targetDate,
    required String iconKey,
    required String colorHex,
  });

  Future<Result<void>> deleteGoal(String id);

  Future<Result<SavingGoalContributionModel>> addContribution({
    required String goalId,
    String? walletId,
    required int amount,
    required DateTime contributedAt,
    String? note,
  });

  Future<Result<void>> deleteContribution(String contributionId);
}

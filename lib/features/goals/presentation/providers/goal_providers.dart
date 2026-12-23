import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/result.dart';
import '../../data/drift_goal_repository.dart';
import '../../domain/goal_model.dart';
import '../../domain/goal_repository.dart';

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftGoalRepository(db);
});

final goalsProvider = StreamProvider<List<SavingGoalModel>>((ref) {
  return ref.watch(goalRepositoryProvider).watchGoals();
});

final goalByIdProvider =
    StreamProvider.family<SavingGoalModel?, String>((ref, id) {
  return ref.watch(goalRepositoryProvider).watchGoalById(id);
});

final goalContributionsProvider =
    StreamProvider.family<List<SavingGoalContributionModel>, String>(
  (ref, goalId) {
    return ref.watch(goalRepositoryProvider).watchContributions(goalId);
  },
);

class GoalController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<Result<SavingGoalModel>> createGoal({
    required String name,
    required int targetAmount,
    DateTime? targetDate,
    required String iconKey,
    required String colorHex,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(goalRepositoryProvider).createGoal(
          name: name,
          targetAmount: targetAmount,
          targetDate: targetDate,
          iconKey: iconKey,
          colorHex: colorHex,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<SavingGoalModel>> updateGoal({
    required String id,
    required String name,
    required int targetAmount,
    DateTime? targetDate,
    required String iconKey,
    required String colorHex,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(goalRepositoryProvider).updateGoal(
          id: id,
          name: name,
          targetAmount: targetAmount,
          targetDate: targetDate,
          iconKey: iconKey,
          colorHex: colorHex,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> deleteGoal(String id) async {
    state = const AsyncLoading();
    final result = await ref.read(goalRepositoryProvider).deleteGoal(id);
    state = const AsyncData(null);
    return result;
  }

  Future<Result<SavingGoalContributionModel>> addContribution({
    required String goalId,
    String? walletId,
    required int amount,
    required DateTime contributedAt,
    String? note,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(goalRepositoryProvider).addContribution(
          goalId: goalId,
          walletId: walletId,
          amount: amount,
          contributedAt: contributedAt,
          note: note,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> deleteContribution(String contributionId) async {
    state = const AsyncLoading();
    final result = await ref
        .read(goalRepositoryProvider)
        .deleteContribution(contributionId);
    state = const AsyncData(null);
    return result;
  }
}

final goalControllerProvider = AsyncNotifierProvider<GoalController, void>(
  GoalController.new,
);

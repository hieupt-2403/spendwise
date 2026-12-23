import 'package:equatable/equatable.dart';

/// Hằng số ràng buộc nghiệp vụ cho Mục tiêu tiết kiệm (`021`).
abstract final class GoalConstraints {
  static const int minNameLength = 1;
  static const int maxNameLength = 40;
  static const int minAmount = 1;
  static const int maxAmount = 999999999999;
  static const int maxNoteLength = 200;
}

/// Model domain cho mục tiêu tiết kiệm.
class SavingGoalModel extends Equatable {
  const SavingGoalModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    this.targetDate,
    required this.iconKey,
    required this.colorHex,
    required this.isCompleted,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String name;
  final int targetAmount;
  final int currentAmount;
  final DateTime? targetDate;
  final String iconKey;
  final String colorHex;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  double get progress =>
      targetAmount <= 0 ? 0.0 : (currentAmount / targetAmount);

  int get remainingAmount {
    final diff = targetAmount - currentAmount;
    return diff > 0 ? diff : 0;
  }

  @override
  List<Object?> get props => [
        id,
        name,
        targetAmount,
        currentAmount,
        targetDate,
        iconKey,
        colorHex,
        isCompleted,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

/// Model domain cho 1 lần nạp tiền vào mục tiêu tiết kiệm.
class SavingGoalContributionModel extends Equatable {
  const SavingGoalContributionModel({
    required this.id,
    required this.goalId,
    this.walletId,
    required this.amount,
    required this.contributedAt,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String goalId;
  final String? walletId;
  final int amount;
  final DateTime contributedAt;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  @override
  List<Object?> get props => [
        id,
        goalId,
        walletId,
        amount,
        contributedAt,
        note,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

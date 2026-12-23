import 'package:equatable/equatable.dart';

import '../../../shared/widgets/app_progress_bar.dart';

/// Hằng số ràng buộc nghiệp vụ cho Ngân sách (`021`).
abstract final class BudgetConstraints {
  static const int minAmountLimit = 1;
  static const int maxAmountLimit = 999999999999;
  static const String defaultPeriod = 'monthly';
  static const List<int> defaultAlertThresholds = [80, 100];
}

/// Model domain cho một bản ghi ngân sách hàng tháng theo danh mục.
class BudgetModel extends Equatable {
  const BudgetModel({
    required this.id,
    required this.categoryId,
    required this.amountLimit,
    this.period = BudgetConstraints.defaultPeriod,
    required this.startMonth,
    this.alertThresholds = BudgetConstraints.defaultAlertThresholds,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String categoryId;
  final int amountLimit;
  final String period;
  final DateTime startMonth;
  final List<int> alertThresholds;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  @override
  List<Object?> get props => [
        id,
        categoryId,
        amountLimit,
        period,
        startMonth,
        alertThresholds,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

/// Ngân sách kèm số liệu đã chi thực tế từ module `011`.
class BudgetWithProgress extends Equatable {
  const BudgetWithProgress({
    required this.budget,
    required this.spentAmount,
    required this.progress,
    required this.remainingAmount,
    required this.status,
  });

  final BudgetModel budget;
  final int spentAmount;
  final double progress;
  final int remainingAmount;
  final BudgetProgressStatus status;

  @override
  List<Object?> get props => [
        budget,
        spentAmount,
        progress,
        remainingAmount,
        status,
      ];
}

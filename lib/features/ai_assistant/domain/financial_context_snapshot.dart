import 'package:equatable/equatable.dart';

import '../../../core/utils/currency_formatter.dart';

/// Tóm tắt số dư ví (ẩn danh, không chứa UUID hay thông tin định danh tài khoản).
class WalletBalanceBrief extends Equatable {
  const WalletBalanceBrief({
    required this.name,
    required this.typeLabel,
    required this.currentBalance,
  });

  final String name;
  final String typeLabel;
  final int currentBalance;

  @override
  List<Object?> get props => [name, typeLabel, currentBalance];
}

/// Tổng chi theo danh mục trong tháng hiện tại.
class CategorySpendBrief extends Equatable {
  const CategorySpendBrief({
    required this.categoryName,
    required this.totalAmount,
    required this.transactionCount,
    required this.percentage,
  });

  final String categoryName;
  final int totalAmount;
  final int transactionCount;
  final double percentage;

  @override
  List<Object?> get props => [
        categoryName,
        totalAmount,
        transactionCount,
        percentage,
      ];
}

/// Khoản chi tiêu nổi bật trong tháng.
class ExpenseHighlightBrief extends Equatable {
  const ExpenseHighlightBrief({
    required this.categoryName,
    required this.amount,
    required this.occurredAt,
    this.note,
  });

  final String categoryName;
  final int amount;
  final DateTime occurredAt;
  final String? note;

  @override
  List<Object?> get props => [categoryName, amount, occurredAt, note];
}

/// Tiến độ ngân sách tháng theo danh mục.
class BudgetStatusBrief extends Equatable {
  const BudgetStatusBrief({
    required this.categoryName,
    required this.limitAmount,
    required this.spentAmount,
    required this.progressRatio,
  });

  final String categoryName;
  final int limitAmount;
  final int spentAmount;
  final double progressRatio;

  double get percentage => progressRatio * 100;
  bool get isExceeded => progressRatio >= 1.0;
  bool get isWarning => progressRatio >= 0.8 && progressRatio < 1.0;
  int get remainingAmount => limitAmount - spentAmount;

  @override
  List<Object?> get props => [
        categoryName,
        limitAmount,
        spentAmount,
        progressRatio,
      ];
}

/// Tiến độ mục tiêu tiết kiệm hiện có.
class GoalStatusBrief extends Equatable {
  const GoalStatusBrief({
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    this.targetDate,
    this.isCompleted = false,
  });

  final String name;
  final int targetAmount;
  final int currentAmount;
  final DateTime? targetDate;
  final bool isCompleted;

  double get progressRatio =>
      targetAmount <= 0 ? 0.0 : currentAmount / targetAmount;

  int get remainingAmount {
    final diff = targetAmount - currentAmount;
    return diff > 0 ? diff : 0;
  }

  @override
  List<Object?> get props => [
        name,
        targetAmount,
        currentAmount,
        targetDate,
        isCompleted,
      ];
}

/// Ngữ cảnh tài chính ẩn danh tổng hợp từ dữ liệu thật trên thiết bị.
class FinancialContextSnapshot extends Equatable {
  const FinancialContextSnapshot({
    required this.generatedAt,
    required this.totalAssets,
    required this.monthIncome,
    required this.monthExpense,
    required this.previousMonthExpense,
    this.wallets = const [],
    this.topExpenseCategories = const [],
    this.topExpenses = const [],
    this.budgets = const [],
    this.goals = const [],
  });

  final DateTime generatedAt;
  final int totalAssets;
  final int monthIncome;
  final int monthExpense;
  final int previousMonthExpense;
  final List<WalletBalanceBrief> wallets;
  final List<CategorySpendBrief> topExpenseCategories;
  final List<ExpenseHighlightBrief> topExpenses;
  final List<BudgetStatusBrief> budgets;
  final List<GoalStatusBrief> goals;

  int get netCashFlow => monthIncome - monthExpense;
  int get expenseDeltaVsPreviousMonth => monthExpense - previousMonthExpense;

  double? get expenseChangePercent {
    if (previousMonthExpense <= 0) return null;
    return ((monthExpense - previousMonthExpense) / previousMonthExpense) * 100;
  }

  List<BudgetStatusBrief> get warningOrExceededBudgets =>
      budgets.where((b) => b.progressRatio >= 0.8).toList();

  /// Xuất ngữ cảnh tài chính ẩn danh gọn nhẹ để gửi Gemini (không chứa PII/ID).
  String toPromptText() {
    final buffer = StringBuffer();
    buffer.writeln('NGỮ CẢNH TÀI CHÍNH CÁ NHÂN (ngày ${_formatDdMmYyyy(generatedAt)})');
    buffer.writeln(
      '- Tổng tài sản hiện tại: ${CurrencyFormatter.formatVnd(totalAssets)}',
    );
    buffer.writeln(
      '- Tháng này: Thu ${CurrencyFormatter.formatVnd(monthIncome)} | Chi ${CurrencyFormatter.formatVnd(monthExpense)} | Chênh lệch thu-chi ${CurrencyFormatter.formatVnd(netCashFlow, signMode: AmountSignMode.auto)}',
    );
    if (previousMonthExpense > 0) {
      final delta = expenseDeltaVsPreviousMonth;
      final pct = expenseChangePercent!;
      final trend = delta >= 0 ? 'tăng' : 'giảm';
      buffer.writeln(
        '- Chi tháng trước: ${CurrencyFormatter.formatVnd(previousMonthExpense)} ($trend ${pct.abs().toStringAsFixed(1)}%, tương đương ${CurrencyFormatter.formatVnd(delta.abs())})',
      );
    } else {
      buffer.writeln('- Chi tháng trước: 0\u00A0₫');
    }

    if (wallets.isNotEmpty) {
      buffer.writeln('- Các ví đang hoạt động (${wallets.length}):');
      for (final w in wallets) {
        buffer.writeln(
          '  * ${w.name} (${w.typeLabel}): ${CurrencyFormatter.formatVnd(w.currentBalance)}',
        );
      }
    }

    final limitedCategories = topExpenseCategories.take(6).toList();
    if (limitedCategories.isNotEmpty) {
      buffer.writeln('- Top danh mục chi tháng này:');
      for (final c in limitedCategories) {
        buffer.writeln(
          '  * ${c.categoryName}: ${CurrencyFormatter.formatVnd(c.totalAmount)} (${c.percentage.toStringAsFixed(1)}%, ${c.transactionCount} giao dịch)',
        );
      }
    }

    final limitedExpenses = topExpenses.take(5).toList();
    if (limitedExpenses.isNotEmpty) {
      buffer.writeln('- Top khoản chi lớn trong tháng:');
      for (final e in limitedExpenses) {
        final rawNote = e.note?.trim() ?? '';
        final safeNote = rawNote.length > 40
            ? '${rawNote.substring(0, 40)}...'
            : rawNote;
        final noteSuffix = safeNote.isEmpty ? '' : ' — $safeNote';
        buffer.writeln(
          '  * ${_formatDdMmYyyy(e.occurredAt)} | ${e.categoryName}: ${CurrencyFormatter.formatVnd(e.amount)}$noteSuffix',
        );
      }
    }

    if (budgets.isNotEmpty) {
      buffer.writeln('- Ngân sách tháng:');
      for (final b in budgets) {
        final statusLabel = b.isExceeded
            ? 'VƯỢT NGÂN SÁCH'
            : (b.isWarning ? 'CẢNH BÁO >=80%' : 'An toàn');
        buffer.writeln(
          '  * ${b.categoryName}: đã chi ${CurrencyFormatter.formatVnd(b.spentAmount)} / ${CurrencyFormatter.formatVnd(b.limitAmount)} (${b.percentage.toStringAsFixed(0)}% - $statusLabel)',
        );
      }
    }

    if (goals.isNotEmpty) {
      buffer.writeln('- Mục tiêu tiết kiệm:');
      for (final g in goals) {
        final pct = (g.progressRatio * 100).clamp(0, 999).toStringAsFixed(0);
        final due = g.targetDate == null
            ? ''
            : ', hạn ${_formatDdMmYyyy(g.targetDate!)}';
        final done = g.isCompleted ? ' [Hoàn thành]' : '';
        buffer.writeln(
          '  * ${g.name}: ${CurrencyFormatter.formatVnd(g.currentAmount)} / ${CurrencyFormatter.formatVnd(g.targetAmount)} ($pct%$due)$done',
        );
      }
    }

    return buffer.toString().trim();
  }

  static String _formatDdMmYyyy(DateTime date) {
    final local = date.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final yyyy = local.year.toString().padLeft(4, '0');
    return '$dd/$mm/$yyyy';
  }

  @override
  List<Object?> get props => [
        generatedAt,
        totalAssets,
        monthIncome,
        monthExpense,
        previousMonthExpense,
        wallets,
        topExpenseCategories,
        topExpenses,
        budgets,
        goals,
      ];
}

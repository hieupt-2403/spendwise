import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';

/// Tiêu đề nhóm giao dịch theo ngày địa phương kèm tổng Thu / Chi trong ngày.
class TransactionDayHeader extends StatelessWidget {
  const TransactionDayHeader({
    super.key,
    required this.day,
    required this.totalIncome,
    required this.totalExpense,
  });

  final DateTime day;
  final int totalIncome;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      child: Row(
        children: [
          Expanded(
            child: Text(
              DateFormatter.formatRelativeDay(day),
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (totalIncome > 0) ...[
            Text(
              CurrencyFormatter.formatVnd(
                totalIncome,
                signMode: AmountSignMode.income,
              ),
              style: AppTypography.tabular(
                (theme.textTheme.labelMedium ?? const TextStyle())
                    .copyWith(color: semantic.income),
              ),
            ),
            if (totalExpense > 0) const SizedBox(width: AppSpacing.sm),
          ],
          if (totalExpense > 0)
            Text(
              CurrencyFormatter.formatVnd(
                totalExpense,
                signMode: AmountSignMode.expense,
              ),
              style: AppTypography.tabular(
                (theme.textTheme.labelMedium ?? const TextStyle())
                    .copyWith(color: semantic.expense),
              ),
            ),
        ],
      ),
    );
  }
}

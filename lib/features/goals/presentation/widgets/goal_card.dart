import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/goal_model.dart';

/// Thẻ hiển thị 1 mục tiêu tiết kiệm trong danh sách.
class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.goal,
    required this.onTap,
  });

  final SavingGoalModel goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final colorIndex = ColorPicker.indexOfHex(goal.colorHex);
    final clampedFill = goal.progress.clamp(0.0, 1.0);
    final percentText = '${(goal.progress * 100).round()}%';

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CategoryIcon(
                icon: AppIconRegistry.resolve(goal.iconKey),
                colorIndex: colorIndex,
                size: CategoryIconSize.medium,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (goal.targetDate != null)
                      Text(
                        'Hạn: ${DateFormatter.formatShortDate(goal.targetDate!)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (goal.isCompleted)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.success.withValues(alpha: 0.14),
                    borderRadius: AppRadius.borderSmall,
                  ),
                  child: Text(
                    'Đã hoàn thành',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: semantic.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Text(
                  percentText,
                  style: AppTypography.tabular(
                    (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppRadius.borderFull,
            child: Container(
              height: 8,
              color: colorScheme.surfaceContainerHighest,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: clampedFill,
                  child: Container(
                    decoration: BoxDecoration(
                      color: goal.isCompleted
                          ? semantic.success
                          : semantic.categoryColorAt(colorIndex),
                      borderRadius: AppRadius.borderFull,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  CurrencyFormatter.formatVnd(goal.currentAmount),
                  style: AppTypography.tabular(
                    theme.textTheme.bodySmall ?? const TextStyle(),
                  ),
                ),
              ),
              Text(
                '/ ${CurrencyFormatter.formatVnd(goal.targetAmount)}',
                style: AppTypography.tabular(
                  (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../domain/budget_model.dart';

/// Thẻ hiển thị 1 ngân sách hàng tháng kèm thanh tiến độ cảnh báo `80% / 100%`.
class BudgetCard extends StatelessWidget {
  const BudgetCard({
    super.key,
    required this.item,
    required this.category,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetWithProgress item;
  final CategoryModel? category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final categoryName = category == null
        ? 'Danh mục đã lưu trữ'
        : category!.isArchived
            ? '${category!.name} (Đã lưu trữ)'
            : category!.name;
    final icon = AppIconRegistry.resolve(category?.iconKey ?? 'category');
    final colorIndex = ColorPicker.indexOfHex(category?.colorHex ?? '#475569');

    final badgeInfo = switch (item.status) {
      BudgetProgressStatus.safe => null,
      BudgetProgressStatus.warning => (
          label: 'Sắp chạm hạn mức',
          color: semantic.warning,
        ),
      BudgetProgressStatus.exceeded => (
          label: 'Vượt hạn mức',
          color: semantic.danger,
        ),
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CategoryIcon(
                icon: icon,
                colorIndex: colorIndex,
                size: CategoryIconSize.medium,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categoryName,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (badgeInfo != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeInfo.color.withValues(alpha: 0.14),
                          borderRadius: AppRadius.borderSmall,
                        ),
                        child: Text(
                          badgeInfo.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: badgeInfo.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Sửa hạn mức',
                onPressed: onEdit,
                icon: Icon(
                  Icons.edit_outlined,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: 'Xóa ngân sách',
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppProgressBar(
            progress: item.progress,
            spentAmount: item.spentAmount,
            limitAmount: item.budget.amountLimit,
          ),
        ],
      ),
    );
  }
}

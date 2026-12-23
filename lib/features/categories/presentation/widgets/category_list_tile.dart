import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/category_model.dart';

enum CategoryTileAction {
  edit,
  archive,
  restore,
  delete,
}

/// Dòng hiển thị một danh mục Thu/Chi kèm badge Mặc định / Bắt buộc và menu hành động.
class CategoryListTile extends StatelessWidget {
  const CategoryListTile({
    super.key,
    required this.category,
    required this.onTap,
    required this.onAction,
  });

  final CategoryModel category;
  final VoidCallback onTap;
  final ValueChanged<CategoryTileAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final accentColor = ColorPicker.resolveDisplayColor(
      context,
      category.colorHex,
    );

    return AppCard(
      variant: AppCardVariant.interactive,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: semantic.categoryTintAlpha),
              borderRadius: AppRadius.borderMedium,
            ),
            child: Icon(
              AppIconRegistry.resolve(category.iconKey),
              color: accentColor,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  category.name,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (category.isProtectedOther)
                      _CategoryBadge(
                        label: 'Hệ thống - Bắt buộc',
                        color: colorScheme.primary,
                      )
                    else if (category.isDefault)
                      _CategoryBadge(
                        label: 'Mặc định',
                        color: colorScheme.onSurfaceVariant,
                      )
                    else
                      _CategoryBadge(
                        label: 'Tùy chỉnh',
                        color: colorScheme.secondary,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (!category.isProtectedOther)
            PopupMenuButton<CategoryTileAction>(
              tooltip: 'Tùy chọn danh mục',
              onSelected: onAction,
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: CategoryTileAction.edit,
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 20),
                      SizedBox(width: AppSpacing.sm),
                      Text('Chỉnh sửa'),
                    ],
                  ),
                ),
                if (category.isArchived)
                  const PopupMenuItem(
                    value: CategoryTileAction.restore,
                    child: Row(
                      children: [
                        Icon(Icons.unarchive_outlined, size: 20),
                        SizedBox(width: AppSpacing.sm),
                        Text('Khôi phục'),
                      ],
                    ),
                  )
                else if (category.canArchive)
                  const PopupMenuItem(
                    value: CategoryTileAction.archive,
                    child: Row(
                      children: [
                        Icon(Icons.visibility_off_outlined, size: 20),
                        SizedBox(width: AppSpacing.sm),
                        Text('Ẩn (lưu trữ)'),
                      ],
                    ),
                  ),
                if (category.canDelete)
                  const PopupMenuItem(
                    value: CategoryTileAction.delete,
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, size: 20),
                        SizedBox(width: AppSpacing.sm),
                        Text('Xóa danh mục'),
                      ],
                    ),
                  ),
              ],
            )
          else
            Tooltip(
              message:
                  'Danh mục "Khác" mặc định không thể ẩn hoặc xóa',
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.borderSmall,
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

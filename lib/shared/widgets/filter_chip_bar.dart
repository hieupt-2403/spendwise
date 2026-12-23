import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

/// Mô tả một chip bộ lọc đang được áp dụng trong [FilterChipBar].
class ActiveFilterChipItem {
  const ActiveFilterChipItem({
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;
}

/// Thanh hiển thị các chip bộ lọc đang áp dụng kèm nút gỡ từng chip và nút `Xóa tất cả`.
class FilterChipBar extends StatelessWidget {
  const FilterChipBar({
    super.key,
    required this.items,
    required this.onClearAll,
  });

  final List<ActiveFilterChipItem> items;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          for (final item in items) ...[
            InputChip(
              label: Text(item.label, style: theme.textTheme.labelMedium),
              onDeleted: item.onRemove,
              deleteIconColor: colorScheme.onSurfaceVariant,
              backgroundColor: colorScheme.surfaceContainerHighest,
              side: BorderSide(color: colorScheme.outline),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.borderFull,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: TextButton(
              onPressed: onClearAll,
              child: Text(
                'Xóa tất cả',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

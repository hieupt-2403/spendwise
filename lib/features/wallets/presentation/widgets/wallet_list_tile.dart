import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/wallet_model.dart';

enum WalletTileAction {
  edit,
  archive,
  restore,
  delete,
}

/// Dòng hiển thị một ví tiền kèm số dư, icon kéo thả (chỉ ở tab Đang hoạt động) và menu thao tác.
class WalletListTile extends StatelessWidget {
  const WalletListTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onAction,
    this.reorderIndex,
  });

  final WalletWithBalance item;
  final VoidCallback onTap;
  final ValueChanged<WalletTileAction> onAction;
  final int? reorderIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final wallet = item.wallet;
    final isNegative = item.currentBalance < 0;
    final accentColor = ColorPicker.resolveDisplayColor(context, wallet.colorHex);

    return AppCard(
      variant: AppCardVariant.interactive,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          if (reorderIndex != null) ...[
            ReorderableDragStartListener(
              index: reorderIndex!,
              child: Tooltip(
                message: 'Kéo để sắp xếp thứ tự',
                child: SizedBox(
                  width: AppSpacing.minTouchTarget,
                  height: AppSpacing.minTouchTarget,
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: semantic.categoryTintAlpha),
              borderRadius: AppRadius.borderMedium,
            ),
            child: Icon(
              AppIconRegistry.resolve(wallet.iconKey),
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
                  wallet.name,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  wallet.type.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                CurrencyFormatter.formatVnd(item.currentBalance),
                style: AppTypography.tabular(
                  (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
                    color: isNegative ? semantic.danger : colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          PopupMenuButton<WalletTileAction>(
            tooltip: 'Tùy chọn ví',
            onSelected: onAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: WalletTileAction.edit,
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: AppSpacing.sm),
                    Text('Chỉnh sửa'),
                  ],
                ),
              ),
              if (wallet.isArchived)
                const PopupMenuItem(
                  value: WalletTileAction.restore,
                  child: Row(
                    children: [
                      Icon(Icons.unarchive_outlined, size: 20),
                      SizedBox(width: AppSpacing.sm),
                      Text('Khôi phục'),
                    ],
                  ),
                )
              else
                const PopupMenuItem(
                  value: WalletTileAction.archive,
                  child: Row(
                    children: [
                      Icon(Icons.archive_outlined, size: 20),
                      SizedBox(width: AppSpacing.sm),
                      Text('Lưu trữ'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: WalletTileAction.delete,
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, size: 20),
                    SizedBox(width: AppSpacing.sm),
                    Text('Xóa ví'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

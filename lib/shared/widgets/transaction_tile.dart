import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import 'category_icon.dart';

/// Biến thể hiển thị của [TransactionTile].
enum TransactionTileVariant {
  standard,
  compact,
  aiDraft,
}

/// Loại giao dịch dùng cho [TransactionTile].
enum TransactionKind {
  income,
  expense,
  transfer,
}

/// Dòng hiển thị một giao dịch thu/chi/chuyển khoản chuẩn của SpendWise.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.title,
    required this.amount,
    required this.kind,
    required this.date,
    required this.categoryIcon,
    this.categoryColorIndex = 0,
    this.note,
    this.variant = TransactionTileVariant.standard,
    this.isSelected = false,
    this.isEnabled = true,
    this.onTap,
    this.onDeleteAction,
  });

  final String title;
  final num amount;
  final TransactionKind kind;
  final DateTime date;
  final IconData categoryIcon;
  final int categoryColorIndex;
  final String? note;
  final TransactionTileVariant variant;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback? onTap;
  final VoidCallback? onDeleteAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final amountColor = switch (kind) {
      TransactionKind.income => semantic.income,
      TransactionKind.expense => semantic.expense,
      TransactionKind.transfer => semantic.transfer,
    };

    final signMode = switch (kind) {
      TransactionKind.income => AmountSignMode.income,
      TransactionKind.expense => AmountSignMode.expense,
      TransactionKind.transfer => AmountSignMode.none,
    };

    final formattedAmount = CurrencyFormatter.formatVnd(
      amount,
      signMode: signMode,
    );
    final displayAmount = kind == TransactionKind.transfer
        ? '⇄ $formattedAmount'
        : formattedAmount;

    final isCompact = variant == TransactionTileVariant.compact;
    final isAiDraft = variant == TransactionTileVariant.aiDraft;

    final subtitleParts = <String>[
      if (note != null && note!.trim().isNotEmpty) note!.trim(),
      DateFormatter.formatRelativeDay(date),
    ];

    return Material(
      color: isSelected
          ? colorScheme.primary.withValues(alpha: 0.08)
          : Colors.transparent,
      borderRadius: AppRadius.borderMedium,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: AppRadius.borderMedium,
        child: Opacity(
          opacity: isEnabled ? 1.0 : 0.45,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: isCompact ? AppSpacing.sm : AppSpacing.md,
              ),
              child: Row(
                children: [
                  CategoryIcon(
                    icon: categoryIcon,
                    colorIndex: categoryColorIndex,
                    size: isCompact
                        ? CategoryIconSize.small
                        : CategoryIconSize.medium,
                    isSelected: isSelected,
                    isEnabled: isEnabled,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (isAiDraft)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondary.withValues(
                                    alpha: semantic.categoryTintAlpha,
                                  ),
                                  borderRadius: AppRadius.borderSmall,
                                ),
                                child: Text(
                                  'AI gợi ý',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.secondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitleParts.join(' • '),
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
                        displayAmount,
                        style: AppTypography.tabular(
                          (theme.textTheme.titleMedium ?? const TextStyle())
                              .copyWith(color: amountColor),
                        ),
                      ),
                    ),
                  ),
                  if (onDeleteAction != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      tooltip: 'Xóa giao dịch',
                      onPressed: isEnabled ? onDeleteAction : null,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colorScheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

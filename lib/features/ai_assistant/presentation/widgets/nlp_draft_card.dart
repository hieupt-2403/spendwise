import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../domain/nlp_transaction_draft.dart';

/// Thẻ hiển thị 1 bản nháp giao dịch tách từ NLP/Voice (dùng [TransactionTileVariant.aiDraft]).
class NlpDraftCard extends StatelessWidget {
  const NlpDraftCard({
    super.key,
    required this.draft,
    required this.walletsMap,
    required this.categoriesMap,
    required this.onToggleSelected,
    required this.onEdit,
    required this.onRemove,
  });

  final NlpTransactionDraft draft;
  final Map<String, WalletWithBalance> walletsMap;
  final Map<String, CategoryModel> categoriesMap;
  final VoidCallback onToggleSelected;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final kind = switch (draft.type) {
      TransactionType.income => TransactionKind.income,
      TransactionType.expense => TransactionKind.expense,
      TransactionType.transfer => TransactionKind.transfer,
    };

    final fromWalletName =
        walletsMap[draft.walletId]?.wallet.name ??
        draft.matchedWalletName ??
        'Chưa chọn ví';
    final toWalletName =
        walletsMap[draft.toWalletId]?.wallet.name ?? draft.matchedToWalletName;

    late final String title;
    late final IconData icon;
    late final int colorIndex;

    if (draft.type == TransactionType.transfer) {
      title = '$fromWalletName → ${toWalletName ?? 'Chưa chọn ví đích'}';
      icon = Icons.swap_horiz_rounded;
      colorIndex = 9;
    } else {
      final category = draft.categoryId == null
          ? null
          : categoriesMap[draft.categoryId!];
      title = category?.name ?? draft.matchedCategoryName ?? 'Khác';
      icon = AppIconRegistry.resolve(category?.iconKey ?? 'category');
      colorIndex = category != null
          ? ColorPicker.indexOfHex(category.colorHex)
          : 11;
    }

    final warning = draft.validationWarning;
    final walletSummary = draft.type == TransactionType.transfer
        ? 'Ví nguồn: $fromWalletName'
        : 'Ví: $fromWalletName';

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                child: Center(
                  child: Checkbox(
                    value: draft.isSelected,
                    onChanged: (_) => onToggleSelected(),
                  ),
                ),
              ),
              Expanded(
                child: TransactionTile(
                  title: title,
                  amount: draft.amount,
                  kind: kind,
                  date: draft.occurredAt.toLocal(),
                  categoryIcon: icon,
                  categoryColorIndex: colorIndex,
                  note: draft.note,
                  variant: TransactionTileVariant.aiDraft,
                  isSelected: draft.isSelected,
                  onTap: onEdit,
                  onDeleteAction: onRemove,
                ),
              ),
            ],
          ),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        walletSummary,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (draft.confidenceLabel != null &&
                          draft.confidenceLabel!.trim().isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: AppRadius.borderSmall,
                          ),
                          child: Text(
                            draft.confidenceLabel!,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Sửa'),
                ),
              ],
            ),
          ),
          if (warning != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: semantic.danger.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.large),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: semantic.danger,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      warning,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

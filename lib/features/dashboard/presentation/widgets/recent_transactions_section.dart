import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../wallets/domain/wallet_model.dart';

/// Khối hiển thị 7 giao dịch gần đây trên tab Tổng quan kèm nút "Xem tất cả".
class RecentTransactionsSection extends StatelessWidget {
  const RecentTransactionsSection({
    super.key,
    required this.transactions,
    required this.walletsMap,
    required this.categoriesMap,
    required this.onSeeAll,
    required this.onAddTransaction,
    required this.onTransactionTap,
  });

  final List<TransactionModel> transactions;
  final Map<String, WalletWithBalance> walletsMap;
  final Map<String, CategoryModel> categoriesMap;
  final VoidCallback onSeeAll;
  final VoidCallback onAddTransaction;
  final ValueChanged<TransactionModel> onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: 'Giao dịch gần đây',
          actionLabel: 'Xem tất cả',
          onAction: onSeeAll,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (transactions.isEmpty)
          AppCard(
            variant: AppCardVariant.tinted,
            child: AppEmptyState(
              variant: AppEmptyStateVariant.inline,
              icon: Icons.receipt_long_outlined,
              title: 'Chưa có giao dịch',
              description:
                  'Thêm khoản thu hoặc chi đầu tiên để xem tổng quan và biểu đồ phân tích.',
              actionLabel: 'Thêm giao dịch',
              onAction: onAddTransaction,
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                for (var i = 0; i < transactions.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: AppSpacing.md,
                      endIndent: AppSpacing.md,
                      color: colorScheme.outlineVariant,
                    ),
                  _buildTransactionTile(transactions[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTransactionTile(TransactionModel tx) {
    final kind = switch (tx.type) {
      TransactionType.income => TransactionKind.income,
      TransactionType.expense => TransactionKind.expense,
      TransactionType.transfer => TransactionKind.transfer,
    };

    String title;
    IconData icon;
    int colorIndex;

    if (tx.type == TransactionType.transfer) {
      final fromName = walletsMap[tx.walletId]?.wallet.name ?? 'Ví nguồn';
      final toName = walletsMap[tx.toWalletId]?.wallet.name ?? 'Ví đích';
      title = '$fromName → $toName';
      icon = Icons.swap_horiz_rounded;
      colorIndex = 9;
    } else {
      final cat = categoriesMap[tx.categoryId];
      title = cat?.name ?? 'Khác';
      icon = AppIconRegistry.resolve(cat?.iconKey ?? 'category');
      colorIndex = ColorPicker.indexOfHex(cat?.colorHex ?? '#475569');
    }

    return TransactionTile(
      title: title,
      amount: tx.amount,
      kind: kind,
      date: tx.occurredAt,
      categoryIcon: icon,
      categoryColorIndex: colorIndex,
      note: tx.note,
      variant: TransactionTileVariant.compact,
      onTap: () => onTransactionTap(tx),
    );
  }
}

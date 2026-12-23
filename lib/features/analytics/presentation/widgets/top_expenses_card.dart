import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../../transactions/domain/transaction_model.dart';

/// Card hiển thị Top 5 khoản chi lớn nhất của kỳ (loại trừ chuyển khoản).
class TopExpensesCard extends StatelessWidget {
  const TopExpensesCard({
    super.key,
    required this.expenses,
    required this.categoriesMap,
    required this.onExpenseTap,
  });

  final List<TransactionModel> expenses;
  final Map<String, CategoryModel> categoriesMap;
  final ValueChanged<TransactionModel> onExpenseTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Top 5 khoản chi lớn nhất',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (expenses.isEmpty)
            const AppEmptyState(
              variant: AppEmptyStateVariant.inline,
              icon: Icons.receipt_long_outlined,
              title: 'Chưa có khoản chi',
              description: 'Chưa phát sinh khoản chi nào trong kỳ đang chọn.',
            )
          else
            Column(
              children: [
                for (var i = 0; i < expenses.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: colorScheme.outlineVariant,
                    ),
                  _buildExpenseTile(expenses[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildExpenseTile(TransactionModel tx) {
    final cat = categoriesMap[tx.categoryId];
    return TransactionTile(
      title: cat?.name ?? 'Khác',
      amount: tx.amount,
      kind: TransactionKind.expense,
      date: tx.occurredAt,
      categoryIcon: AppIconRegistry.resolve(cat?.iconKey ?? 'category'),
      categoryColorIndex: ColorPicker.indexOfHex(cat?.colorHex ?? '#475569'),
      note: tx.note,
      variant: TransactionTileVariant.compact,
      onTap: () => onExpenseTap(tx),
    );
  }
}

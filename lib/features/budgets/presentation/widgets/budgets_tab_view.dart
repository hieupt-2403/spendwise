import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../domain/budget_model.dart';
import '../providers/budget_providers.dart';
import 'budget_card.dart';
import 'budget_form_sheet.dart';

/// Phân mục Ngân sách hàng tháng trong tab `/budgets`.
class BudgetsTabView extends ConsumerWidget {
  const BudgetsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final month = ref.watch(selectedBudgetMonthProvider);
    final budgetsAsync = ref.watch(budgetsWithProgressProvider);
    final categoriesMap = ref.watch(allCategoriesMapProvider).value ?? const {};
    final monthLabel = 'Tháng ${DateFormat('MM/yyyy', 'vi_VN').format(month)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Tháng trước',
                onPressed: () => ref
                    .read(selectedBudgetMonthProvider.notifier)
                    .goPreviousMonth(),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  monthLabel,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Tháng sau',
                onPressed: () => ref
                    .read(selectedBudgetMonthProvider.notifier)
                    .goNextMonth(),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: budgetsAsync.when(
            loading: () => const AppLoading(
              variant: AppLoadingVariant.inline,
              message: 'Đang tải ngân sách...',
            ),
            error: (_, _) => AppErrorView(
              title: 'Không thể tải ngân sách',
              message: 'Đã xảy ra lỗi khi đọc dữ liệu cục bộ.',
              onRetry: () => ref.invalidate(budgetsForMonthProvider(month)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return AppEmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Chưa có ngân sách',
                  description:
                      'Thiết lập hạn mức chi tiêu cho từng danh mục để nhận cảnh báo ở mốc 80% và 100%.',
                  actionLabel: 'Tạo ngân sách',
                  onAction: () => BudgetFormSheet.show(context, month: month),
                );
              }

              final totalLimit = items.fold<int>(
                0,
                (sum, e) => sum + e.budget.amountLimit,
              );
              final totalSpent = items.fold<int>(
                0,
                (sum, e) => sum + e.spentAmount,
              );
              final totalRemaining = totalLimit - totalSpent;
              final semantic = AppSemanticColors.of(context);

              return SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      variant: AppCardVariant.tinted,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Tổng quan tháng',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppProgressBar(
                            progress:
                                totalLimit <= 0 ? 0 : totalSpent / totalLimit,
                            spentAmount: totalSpent,
                            limitAmount: totalLimit,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            totalRemaining >= 0
                                ? 'Còn lại: ${CurrencyFormatter.formatVnd(totalRemaining)}'
                                : 'Vượt tổng hạn mức: ${CurrencyFormatter.formatVnd(-totalRemaining)}',
                            style: AppTypography.tabular(
                              (theme.textTheme.bodySmall ?? const TextStyle())
                                  .copyWith(
                                color: totalRemaining >= 0
                                    ? semantic.success
                                    : semantic.danger,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = !ResponsiveBreakpoints.isMobile(
                          constraints.maxWidth,
                        );
                        if (!isWide) {
                          return Column(
                            children: [
                              for (final item in items) ...[
                                BudgetCard(
                                  item: item,
                                  category: categoriesMap[item.budget.categoryId],
                                  onEdit: () => BudgetFormSheet.show(
                                    context,
                                    month: month,
                                    existing: item.budget,
                                  ),
                                  onDelete: () =>
                                      _confirmDelete(context, ref, item),
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                            ],
                          );
                        }

                        final itemWidth =
                            (constraints.maxWidth - AppSpacing.md) / 2;
                        return Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: [
                            for (final item in items)
                              SizedBox(
                                width: itemWidth,
                                child: BudgetCard(
                                  item: item,
                                  category: categoriesMap[item.budget.categoryId],
                                  onEdit: () => BudgetFormSheet.show(
                                    context,
                                    month: month,
                                    existing: item.budget,
                                  ),
                                  onDelete: () =>
                                      _confirmDelete(context, ref, item),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    BudgetWithProgress item,
  ) async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Xóa ngân sách?',
      message: 'Ngân sách này sẽ bị xóa khỏi tháng đang xem.',
      confirmLabel: 'Xóa',
      variant: AppDialogVariant.destructive,
    );
    if (confirmed != true || !context.mounted) return;
    await ref
        .read(budgetControllerProvider.notifier)
        .deleteBudget(item.budget.id);
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../domain/goal_model.dart';
import '../providers/goal_providers.dart';
import '../widgets/contribution_form_sheet.dart';
import '../widgets/goal_form_sheet.dart';

/// Màn hình chi tiết mục tiêu tiết kiệm (`/goals/:id`).
class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final goalAsync = ref.watch(goalByIdProvider(goalId));
    final contributionsAsync = ref.watch(goalContributionsProvider(goalId));
    final walletsMap = ref.watch(allWalletsMapProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết mục tiêu'),
        actions: [
          if (goalAsync.value != null) ...[
            IconButton(
              tooltip: 'Sửa mục tiêu',
              onPressed: () => GoalFormSheet.show(
                context,
                existing: goalAsync.value!,
              ),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Xóa mục tiêu',
              onPressed: () => _confirmDeleteGoal(context, ref),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ],
      ),
      body: goalAsync.when(
        loading: () => const AppLoading(variant: AppLoadingVariant.inline),
        error: (_, _) => AppErrorView(
          title: 'Không thể tải mục tiêu',
          message: 'Đã xảy ra lỗi khi đọc dữ liệu cục bộ.',
          onRetry: () => ref.invalidate(goalByIdProvider(goalId)),
        ),
        data: (goal) {
          if (goal == null) {
            return AppEmptyState(
              icon: Icons.savings_outlined,
              title: 'Không tìm thấy mục tiêu',
              description: 'Mục tiêu này có thể đã bị xóa.',
              actionLabel: 'Quay lại',
              onAction: () => context.pop(),
            );
          }

          final colorIndex = ColorPicker.indexOfHex(goal.colorHex);
          final clampedFill = goal.progress.clamp(0.0, 1.0);
          final contributions = contributionsAsync.value ?? const [];

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ResponsiveBreakpoints.maxFormWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  96,
                ),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            CategoryIcon(
                              icon: AppIconRegistry.resolve(goal.iconKey),
                              colorIndex: colorIndex,
                              size: CategoryIconSize.large,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    goal.name,
                                    style: theme.textTheme.headlineSmall,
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
                                  vertical: 4,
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
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          CurrencyFormatter.formatVnd(goal.currentAmount),
                          style: AppTypography.tabular(
                            (theme.textTheme.displaySmall ?? const TextStyle())
                                .copyWith(
                              color: goal.isCompleted
                                  ? semantic.success
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          'Mục tiêu: ${CurrencyFormatter.formatVnd(goal.targetAmount)} (${(goal.progress * 100).round()}%)',
                          style: AppTypography.tabular(
                            (theme.textTheme.bodyMedium ?? const TextStyle())
                                .copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ClipRRect(
                          borderRadius: AppRadius.borderFull,
                          child: Container(
                            height: 10,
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
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: 'Nạp tiền',
                          icon: Icons.add_rounded,
                          onPressed: () => ContributionFormSheet.show(
                            context,
                            goalId: goal.id,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const AppSectionHeader(title: 'Lịch sử đóng góp'),
                  const SizedBox(height: AppSpacing.sm),
                  if (contributions.isEmpty)
                    const AppCard(
                      variant: AppCardVariant.tinted,
                      child: AppEmptyState(
                        variant: AppEmptyStateVariant.inline,
                        icon: Icons.history_rounded,
                        title: 'Chưa có lần nạp nào',
                        description:
                            'Bấm "Nạp tiền" để ghi lại khoản đóng góp đầu tiên.',
                      ),
                    )
                  else
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < contributions.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                color: colorScheme.outlineVariant,
                              ),
                            _ContributionRow(
                              item: contributions[i],
                              walletName: contributions[i].walletId == null
                                  ? null
                                  : walletsMap[contributions[i].walletId]
                                      ?.wallet
                                      .name,
                              onDelete: () => _confirmDeleteContribution(
                                context,
                                ref,
                                contributions[i],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteGoal(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Xóa mục tiêu?',
      message: 'Mục tiêu này sẽ bị xóa khỏi danh sách của bạn.',
      confirmLabel: 'Xóa',
      variant: AppDialogVariant.destructive,
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(goalControllerProvider.notifier).deleteGoal(goalId);
    if (context.mounted) context.pop();
  }

  Future<void> _confirmDeleteContribution(
    BuildContext context,
    WidgetRef ref,
    SavingGoalContributionModel item,
  ) async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Xóa khoản đóng góp?',
      message:
          'Số tiền ${CurrencyFormatter.formatVnd(item.amount)} sẽ được trừ lại khỏi tiến độ mục tiêu.',
      confirmLabel: 'Xóa',
      variant: AppDialogVariant.destructive,
    );
    if (confirmed != true || !context.mounted) return;
    await ref
        .read(goalControllerProvider.notifier)
        .deleteContribution(item.id);
  }
}

class _ContributionRow extends StatelessWidget {
  const _ContributionRow({
    required this.item,
    required this.walletName,
    required this.onDelete,
  });

  final SavingGoalContributionModel item;
  final String? walletName;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final subtitleParts = <String>[
      DateFormatter.formatShortDate(item.contributedAt),
      ?walletName,
      if (item.note != null && item.note!.isNotEmpty) item.note!,
    ];

    return ListTile(
      leading: Icon(Icons.south_west_rounded, color: semantic.income),
      title: Text(
        CurrencyFormatter.formatVnd(
          item.amount,
          signMode: AmountSignMode.income,
        ),
        style: AppTypography.tabular(
          (theme.textTheme.titleSmall ?? const TextStyle())
              .copyWith(color: semantic.income),
        ),
      ),
      subtitle: Text(
        subtitleParts.join(' • '),
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        tooltip: 'Xóa khoản đóng góp',
        onPressed: onDelete,
        icon: Icon(
          Icons.delete_outline_rounded,
          color: colorScheme.onSurfaceVariant,
          size: 20,
        ),
      ),
    );
  }
}

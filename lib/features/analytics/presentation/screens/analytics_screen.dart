import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../transactions/domain/transaction_filter.dart';
import '../../domain/analytics_period.dart';
import '../providers/analytics_providers.dart';
import '../widgets/cash_flow_bar_card.dart';
import '../widgets/cash_flow_line_card.dart';
import '../widgets/category_breakdown_card.dart';
import '../widgets/period_selector_bar.dart';
import '../widgets/top_expenses_card.dart';

/// Màn hình tab Thống kê (`/statistics`) — responsive 1 cột (Mobile) và 2 cột (Tablet/Desktop).
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(analyticsPeriodProvider);
    final pieType = ref.watch(analyticsPieTypeProvider);
    final selectedSliceId = ref.watch(analyticsSelectedSliceIdProvider);

    final summaryAsync = ref.watch(analyticsSummaryProvider);
    final pieDataAsync = ref.watch(analyticsPieDataProvider);
    final barSeriesAsync = ref.watch(analyticsBarSeriesProvider);
    final lineSeriesAsync = ref.watch(analyticsLineSeriesProvider);
    final topExpensesAsync = ref.watch(analyticsTopExpensesProvider);
    final categoriesMap = ref.watch(allCategoriesMapProvider).value ?? const {};

    final hasError = summaryAsync.hasError ||
        pieDataAsync.hasError ||
        barSeriesAsync.hasError ||
        lineSeriesAsync.hasError ||
        topExpensesAsync.hasError;

    final isLoading = summaryAsync.isLoading ||
        pieDataAsync.isLoading ||
        barSeriesAsync.isLoading ||
        lineSeriesAsync.isLoading ||
        topExpensesAsync.isLoading;

    final barSubtitle = switch (period.type) {
      AnalyticsPeriodType.week => 'Theo từng ngày trong tuần (T2–CN)',
      AnalyticsPeriodType.month => 'Theo từng tuần trong tháng',
      AnalyticsPeriodType.year => 'Theo từng tháng trong năm (T1–T12)',
    };
    final lineSubtitle = switch (period.type) {
      AnalyticsPeriodType.week => 'Biến động theo từng ngày trong tuần',
      AnalyticsPeriodType.month => 'Biến động theo từng ngày trong tháng',
      AnalyticsPeriodType.year => 'Biến động theo từng tháng trong năm',
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PeriodSelectorBar(
            period: period,
            onTypeChanged: (type) =>
                ref.read(analyticsPeriodProvider.notifier).setType(type),
            onPrevious: () =>
                ref.read(analyticsPeriodProvider.notifier).goPrevious(),
            onNext: () => ref.read(analyticsPeriodProvider.notifier).goNext(),
          ),
          const SizedBox(height: AppSpacing.md),
          if (hasError)
            AppErrorView(
              title: 'Không thể tải thống kê',
              message:
                  'Đã xảy ra lỗi khi đọc dữ liệu cục bộ. Vui lòng thử lại.',
              onRetry: () {
                ref.invalidate(analyticsPeriodProvider);
              },
            )
          else if (isLoading)
            const AppLoading(
              variant: AppLoadingVariant.inline,
              message: 'Đang tổng hợp biểu đồ...',
            )
          else ...[
            _PeriodSummaryStrip(summary: summaryAsync.value!),
            const SizedBox(height: AppSpacing.lg),
            if (summaryAsync.value!.totalIncome == 0 &&
                summaryAsync.value!.totalExpense == 0)
              AppCard(
                variant: AppCardVariant.tinted,
                child: AppEmptyState(
                  variant: AppEmptyStateVariant.inline,
                  icon: Icons.insert_chart_outlined_rounded,
                  title: 'Chưa có dữ liệu thu/chi trong kỳ',
                  description:
                      'Thêm giao dịch đầu tiên hoặc chuyển sang kỳ trước để xem biểu đồ phân tích.',
                  actionLabel: 'Thêm giao dịch',
                  onAction: () =>
                      context.push(AppRoutes.transactionNewPath()),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide =
                      !ResponsiveBreakpoints.isMobile(constraints.maxWidth);

                  final pieCard = CategoryBreakdownCard(
                    pieData: pieDataAsync.value!,
                    pieType: pieType,
                    selectedSliceId: selectedSliceId,
                    onTypeChanged: (type) =>
                        ref.read(analyticsPieTypeProvider.notifier).setType(type),
                    onSliceSelected: (id) => ref
                        .read(analyticsSelectedSliceIdProvider.notifier)
                        .select(id),
                  );
                  final topCard = TopExpensesCard(
                    expenses: topExpensesAsync.value ?? const [],
                    categoriesMap: categoriesMap,
                    onExpenseTap: (tx) =>
                        context.push(AppRoutes.transactionDetailPath(tx.id)),
                  );
                  final barCard = CashFlowBarCard(
                    points: barSeriesAsync.value ?? const [],
                    subtitle: barSubtitle,
                  );
                  final lineCard = CashFlowLineCard(
                    points: lineSeriesAsync.value ?? const [],
                    subtitle: lineSubtitle,
                  );

                  if (isWide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: pieCard),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(flex: 5, child: topCard),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: barCard),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(child: lineCard),
                          ],
                        ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      pieCard,
                      const SizedBox(height: AppSpacing.lg),
                      barCard,
                      const SizedBox(height: AppSpacing.lg),
                      lineCard,
                      const SizedBox(height: AppSpacing.lg),
                      topCard,
                    ],
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

class _PeriodSummaryStrip extends StatelessWidget {
  const _PeriodSummaryStrip({required this.summary});

  final TransactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final net = summary.netCashFlow;
    final netColor = net > 0
        ? semantic.income
        : (net < 0 ? semantic.expense : colorScheme.onSurface);

    return AppCard(
      variant: AppCardVariant.tinted,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: _SummaryItem(
              label: 'Thu',
              value: CurrencyFormatter.formatVnd(
                summary.totalIncome,
                signMode: AmountSignMode.income,
              ),
              color: semantic.income,
            ),
          ),
          Expanded(
            child: _SummaryItem(
              label: 'Chi',
              value: CurrencyFormatter.formatVnd(
                summary.totalExpense,
                signMode: AmountSignMode.expense,
              ),
              color: semantic.expense,
            ),
          ),
          Expanded(
            child: _SummaryItem(
              label: 'Chênh lệch',
              value: CurrencyFormatter.formatVnd(
                net,
                signMode: AmountSignMode.auto,
              ),
              color: netColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppTypography.tabular(
              (theme.textTheme.titleSmall ?? const TextStyle())
                  .copyWith(color: color),
            ),
          ),
        ),
      ],
    );
  }
}

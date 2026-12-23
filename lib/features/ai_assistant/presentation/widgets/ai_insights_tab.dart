import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/financial_context_snapshot.dart';
import '../../domain/spending_insight_report.dart';
import '../providers/ai_assistant_providers.dart';

/// Tab 3: Phân tích thói quen chi tiêu (tóm tắt cục bộ + báo cáo Gemini / fallback).
class AiInsightsTab extends ConsumerStatefulWidget {
  const AiInsightsTab({super.key});

  @override
  ConsumerState<AiInsightsTab> createState() => _AiInsightsTabState();
}

class _AiInsightsTabState extends ConsumerState<AiInsightsTab> {
  bool _autoRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final snapshotAsync = ref.read(financialContextSnapshotProvider);
      if (snapshotAsync.hasValue) {
        _autoRequested = true;
        ref.read(aiInsightControllerProvider.notifier).loadInsights();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<FinancialContextSnapshot>>(
      financialContextSnapshotProvider,
      (_, next) {
        if (!_autoRequested && next.hasValue && mounted) {
          _autoRequested = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ref.read(aiInsightControllerProvider.notifier).loadInsights();
          });
        }
      },
    );

    final snapshotAsync = ref.watch(financialContextSnapshotProvider);
    final insightState = ref.watch(aiInsightControllerProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    if (snapshotAsync.hasError) {
      return AppErrorView(
        title: 'Không thể tổng hợp số liệu chi tiêu',
        message: 'Vui lòng thử lại sau.',
        onRetry: () => ref.invalidate(financialContextSnapshotProvider),
      );
    }

    if (!snapshotAsync.hasValue) {
      return const AppLoading(
        variant: AppLoadingVariant.inline,
        message: 'Đang tổng hợp dữ liệu tài chính tháng...',
      );
    }

    final snapshot = snapshotAsync.value!;
    final report = insightState.report;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            title: 'Tóm tắt thực tế tháng này',
            subtitle: 'Tính trực tiếp từ dữ liệu trên thiết bị (hỗ trợ ngoại tuyến)',
          ),
          const SizedBox(height: AppSpacing.md),
          _LocalMetricsGrid(snapshot: snapshot),
          if (snapshot.warningOrExceededBudgets.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: semantic.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Ngân sách cần chú ý (>= 80%)',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final budget in snapshot.warningOrExceededBudgets) ...[
                    AppProgressBar(
                      progress: budget.progressRatio,
                      label: budget.categoryName,
                      spentAmount: budget.spentAmount,
                      limitAmount: budget.limitAmount,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phân tích thói quen & Gợi ý AI',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      report?.isFallback == true
                          ? 'Đang dùng báo cáo định lượng cục bộ'
                          : 'Báo cáo phân tích theo ngữ cảnh tháng hiện tại',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton(
                label: 'Làm mới',
                icon: Icons.refresh_rounded,
                variant: AppButtonVariant.secondary,
                isLoading: insightState.isLoading,
                onPressed: insightState.isLoading
                    ? null
                    : () => ref
                          .read(aiInsightControllerProvider.notifier)
                          .loadInsights(forceRefresh: true),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (insightState.isLoading && report == null)
            const AppCard(
              child: AppLoading(
                variant: AppLoadingVariant.inline,
                message: 'Đang phân tích thói quen chi tiêu...',
              ),
            )
          else if (insightState.errorMessage != null && report == null)
            AppErrorView(
              title: 'Chưa thể tạo báo cáo AI',
              message: insightState.errorMessage!,
              onRetry: () => ref
                  .read(aiInsightControllerProvider.notifier)
                  .loadInsights(forceRefresh: true),
            )
          else if (report != null)
            _InsightReportSection(report: report),
        ],
      ),
    );
  }
}

class _LocalMetricsGrid extends StatelessWidget {
  const _LocalMetricsGrid({required this.snapshot});

  final FinancialContextSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final topCategory = snapshot.topExpenseCategories.isEmpty
        ? null
        : snapshot.topExpenseCategories.first;

    final pctChange = snapshot.expenseChangePercent;
    final expenseSubtitle = pctChange == null
        ? 'Tháng trước: 0\u00A0₫'
        : '${pctChange >= 0 ? 'Tăng' : 'Giảm'} ${pctChange.abs().toStringAsFixed(1)}% so với tháng trước';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTwoColumn = constraints.maxWidth >= 600;
        final cards = [
          _MetricCard(
            title: 'Thu tháng này',
            value: CurrencyFormatter.formatVnd(
              snapshot.monthIncome,
              signMode: AmountSignMode.income,
            ),
            valueColor: semantic.income,
            subtitle: 'Tổng tài sản: ${CurrencyFormatter.formatVnd(snapshot.totalAssets)}',
          ),
          _MetricCard(
            title: 'Chi tháng này',
            value: CurrencyFormatter.formatVnd(
              snapshot.monthExpense,
              signMode: AmountSignMode.expense,
            ),
            valueColor: semantic.expense,
            subtitle: expenseSubtitle,
          ),
          _MetricCard(
            title: 'Chênh lệch thu - chi',
            value: CurrencyFormatter.formatVnd(
              snapshot.netCashFlow,
              signMode: AmountSignMode.auto,
            ),
            valueColor: snapshot.netCashFlow >= 0
                ? semantic.income
                : semantic.danger,
            subtitle: snapshot.netCashFlow >= 0
                ? 'Dòng tiền tháng đang dương'
                : 'Chi tiêu đang vượt thu nhập',
          ),
          _MetricCard(
            title: 'Danh mục chi cao nhất',
            value: topCategory?.categoryName ?? 'Chưa có',
            valueColor: theme.colorScheme.onSurface,
            subtitle: topCategory == null
                ? 'Chưa ghi nhận khoản chi trong tháng'
                : '${CurrencyFormatter.formatVnd(topCategory.totalAmount)} (${topCategory.percentage.toStringAsFixed(1)}%)',
          ),
        ];

        if (!isTwoColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i < cards.length - 1) const SizedBox(height: AppSpacing.md),
              ],
            ],
          );
        }

        final halfWidth = (constraints.maxWidth - AppSpacing.md) / 2;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final card in cards)
              SizedBox(width: halfWidth, child: card),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.valueColor,
    required this.subtitle,
  });

  final String title;
  final String value;
  final Color valueColor;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.tabular(
                (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _InsightReportSection extends StatelessWidget {
  const _InsightReportSection({required this.report});

  final SpendingInsightReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final (severityColor, severityIcon) = switch (report.severity) {
      InsightSeverity.positive => (
          semantic.success,
          Icons.check_circle_outline_rounded,
        ),
      InsightSeverity.warning => (
          semantic.warning,
          Icons.warning_amber_rounded,
        ),
      InsightSeverity.critical => (
          semantic.danger,
          Icons.error_outline_rounded,
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (report.noticeMessage != null &&
            report.noticeMessage!.trim().isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: semantic.warning.withValues(alpha: 0.1),
              borderRadius: AppRadius.borderMedium,
              border: Border.all(
                color: semantic.warning.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.offline_bolt_outlined,
                  size: 18,
                  color: semantic.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    report.noticeMessage!,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(severityIcon, color: severityColor),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      report.headline,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              if (report.savingPotentialVnd > 0) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.income.withValues(alpha: 0.1),
                    borderRadius: AppRadius.borderMedium,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.savings_outlined,
                        size: 18,
                        color: semantic.income,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          'Tiềm năng tiết kiệm: ${CurrencyFormatter.formatVnd(report.savingPotentialVnd)}/tháng',
                          style: AppTypography.tabular(
                            (theme.textTheme.labelLarge ?? const TextStyle())
                                .copyWith(color: semantic.income),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (report.highlights.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _BulletCard(
            title: 'Điểm nổi bật',
            icon: Icons.insights_rounded,
            accentColor: colorScheme.primary,
            items: report.highlights,
          ),
        ],
        if (report.warnings.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _BulletCard(
            title: 'Cảnh báo cần lưu ý',
            icon: Icons.warning_amber_rounded,
            accentColor: semantic.warning,
            items: report.warnings,
          ),
        ],
        if (report.recommendations.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _BulletCard(
            title: 'Khuyến nghị tiết kiệm',
            icon: Icons.lightbulb_outline_rounded,
            accentColor: semantic.income,
            items: report.recommendations,
          ),
        ],
      ],
    );
  }
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: accentColor),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(title, style: theme.textTheme.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < items.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(items[i], style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
            if (i < items.length - 1) const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

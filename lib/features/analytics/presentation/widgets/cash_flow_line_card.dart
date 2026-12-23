import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/analytics_chart_mapper.dart';
import '../../domain/analytics_chart_models.dart';

/// Card Line chart thể hiện xu hướng Thu và Chi liên tục qua các mốc trong kỳ.
class CashFlowLineCard extends StatelessWidget {
  const CashFlowLineCard({
    super.key,
    required this.points,
    required this.subtitle,
  });

  final List<ChartSeriesPoint> points;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final hasData = points.any((p) => p.income > 0 || p.expense > 0);
    final maxValue = points.fold<int>(0, (prev, p) {
      final localMax = p.income > p.expense ? p.income : p.expense;
      return localMax > prev ? localMax : prev;
    });

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Xu hướng dòng tiền', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              _DotLabel(label: 'Thu', color: semantic.income),
              _DotLabel(label: 'Chi', color: semantic.expense),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (!hasData)
            const AppEmptyState(
              variant: AppEmptyStateVariant.inline,
              icon: Icons.show_chart_rounded,
              title: 'Chưa có dữ liệu',
              description: 'Chưa phát sinh thu hoặc chi để vẽ xu hướng.',
            )
          else
            AppLineChart(
              points: [
                for (final p in points)
                  AppLineChartPoint(
                    axisLabel: p.axisLabel,
                    tooltipLabel: p.tooltipLabel,
                    primaryValue: p.income,
                    secondaryValue: p.expense,
                    showAxisLabel: p.showAxisLabel,
                  ),
              ],
              primaryColor: semantic.income,
              secondaryColor: semantic.expense,
              primaryLabel: 'Thu',
              secondaryLabel: 'Chi',
              maxY: computeNiceAxisMax(maxValue),
            ),
        ],
      ),
    );
  }
}

class _DotLabel extends StatelessWidget {
  const _DotLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

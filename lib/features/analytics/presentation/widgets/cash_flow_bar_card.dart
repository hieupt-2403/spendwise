import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/analytics_chart_mapper.dart';
import '../../domain/analytics_chart_models.dart';

/// Card Bar chart so sánh Thu và Chi theo ngày / tuần / tháng trong kỳ.
class CashFlowBarCard extends StatelessWidget {
  const CashFlowBarCard({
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
          Text('Thu và Chi', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SeriesLegendRow(
            incomeColor: semantic.income,
            expenseColor: semantic.expense,
          ),
          const SizedBox(height: AppSpacing.md),
          if (!hasData)
            const AppEmptyState(
              variant: AppEmptyStateVariant.inline,
              icon: Icons.bar_chart_rounded,
              title: 'Chưa có dữ liệu',
              description: 'Chưa phát sinh thu hoặc chi trong kỳ này.',
            )
          else
            AppBarChart(
              groups: [
                for (final p in points)
                  AppBarChartGroup(
                    axisLabel: p.axisLabel,
                    tooltipLabel: p.tooltipLabel,
                    primaryValue: p.income,
                    secondaryValue: p.expense,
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

class _SeriesLegendRow extends StatelessWidget {
  const _SeriesLegendRow({
    required this.incomeColor,
    required this.expenseColor,
  });

  final Color incomeColor;
  final Color expenseColor;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.xs,
      children: [
        _LegendDot(label: 'Thu', color: incomeColor, style: style),
        _LegendDot(label: 'Chi', color: expenseColor, style: style),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.label,
    required this.color,
    required this.style,
  });

  final String label;
  final Color color;
  final TextStyle? style;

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
        Text(label, style: style),
      ],
    );
  }
}

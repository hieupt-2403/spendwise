import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/currency_formatter.dart';

/// Một nhóm cột đôi (Thu / Chi) cho [AppBarChart].
class AppBarChartGroup {
  const AppBarChartGroup({
    required this.axisLabel,
    required this.tooltipLabel,
    required this.primaryValue,
    required this.secondaryValue,
  });

  final String axisLabel;
  final String tooltipLabel;
  final num primaryValue;
  final num secondaryValue;
}

/// Biểu đồ cột nhóm (Grouped Bar Chart) dùng chung của SpendWise.
class AppBarChart extends StatelessWidget {
  const AppBarChart({
    super.key,
    required this.groups,
    required this.primaryColor,
    required this.secondaryColor,
    required this.primaryLabel,
    required this.secondaryLabel,
    this.maxY,
    this.height = 220,
  });

  final List<AppBarChartGroup> groups;
  final Color primaryColor;
  final Color secondaryColor;
  final String primaryLabel;
  final String secondaryLabel;
  final double? maxY;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final resolvedMaxY = _resolveSafeMaxY();
    final interval = resolvedMaxY / 4;
    final barWidth = groups.length > 8 ? 6.0 : 10.0;

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: resolvedMaxY,
          minY: 0,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => colorScheme.inverseSurface,
              tooltipBorderRadius: AppRadius.borderSmall,
              tooltipPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                if (groupIndex < 0 || groupIndex >= groups.length) return null;
                final item = groups[groupIndex];
                return BarTooltipItem(
                  '${item.tooltipLabel}\n'
                  '$primaryLabel: ${CurrencyFormatter.formatVnd(item.primaryValue)}\n'
                  '$secondaryLabel: ${CurrencyFormatter.formatVnd(item.secondaryValue)}',
                  AppTypography.tabular(
                    (theme.textTheme.labelSmall ?? const TextStyle()).copyWith(
                      color: colorScheme.onInverseSurface,
                    ),
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  if (value < 0 || value > resolvedMaxY) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: AppSpacing.xs,
                    child: Text(
                      CurrencyFormatter.formatCompactVnd(value),
                      style: AppTypography.tabular(
                        (theme.textTheme.labelSmall ?? const TextStyle())
                            .copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= groups.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: AppSpacing.xs,
                    child: Text(
                      groups[index].axisLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < groups.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 3,
                barRods: [
                  BarChartRodData(
                    toY: groups[i].primaryValue.toDouble().clamp(0, resolvedMaxY),
                    color: primaryColor,
                    width: barWidth,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.small / 2),
                    ),
                  ),
                  BarChartRodData(
                    toY: groups[i]
                        .secondaryValue
                        .toDouble()
                        .clamp(0, resolvedMaxY),
                    color: secondaryColor,
                    width: barWidth,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.small / 2),
                    ),
                  ),
                ],
              ),
          ],
        ),
        duration: const Duration(milliseconds: 220),
      ),
    );
  }

  double _resolveSafeMaxY() {
    if (maxY != null && maxY! > 0) return maxY!;
    var highest = 0.0;
    for (final g in groups) {
      if (g.primaryValue > highest) highest = g.primaryValue.toDouble();
      if (g.secondaryValue > highest) highest = g.secondaryValue.toDouble();
    }
    return highest <= 0 ? 1000.0 : highest * 1.2;
  }
}

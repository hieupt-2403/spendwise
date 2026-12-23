import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/currency_formatter.dart';

/// Một mốc dữ liệu cho biểu đồ đường 2 series ([AppLineChart]).
class AppLineChartPoint {
  const AppLineChartPoint({
    required this.axisLabel,
    required this.tooltipLabel,
    required this.primaryValue,
    required this.secondaryValue,
    this.showAxisLabel = true,
  });

  final String axisLabel;
  final String tooltipLabel;
  final num primaryValue;
  final num secondaryValue;
  final bool showAxisLabel;
}

/// Biểu đồ đường (Dual Line Chart) xu hướng Thu / Chi dùng chung của SpendWise.
class AppLineChart extends StatelessWidget {
  const AppLineChart({
    super.key,
    required this.points,
    required this.primaryColor,
    required this.secondaryColor,
    required this.primaryLabel,
    required this.secondaryLabel,
    this.maxY,
    this.height = 220,
  });

  final List<AppLineChartPoint> points;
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
    final showDots = points.length <= 14;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: points.length <= 1 ? 1 : (points.length - 1).toDouble(),
          minY: 0,
          maxY: resolvedMaxY,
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
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => colorScheme.inverseSurface,
              tooltipBorderRadius: AppRadius.borderSmall,
              tooltipPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              getTooltipItems: (touchedSpots) {
                return [
                  for (var i = 0; i < touchedSpots.length; i++)
                    _buildTooltipItem(
                      theme: theme,
                      colorScheme: colorScheme,
                      spot: touchedSpots[i],
                      isFirst: i == 0,
                    ),
                ];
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
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  final point = points[index];
                  if (!point.showAxisLabel) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: AppSpacing.xs,
                    child: Text(
                      point.axisLabel,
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
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(
                    i.toDouble(),
                    points[i].primaryValue.toDouble().clamp(0, resolvedMaxY),
                  ),
              ],
              isCurved: true,
              preventCurveOverShooting: true,
              color: primaryColor,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(show: showDots),
              belowBarData: BarAreaData(
                show: true,
                color: primaryColor.withValues(alpha: 0.08),
              ),
            ),
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(
                    i.toDouble(),
                    points[i].secondaryValue.toDouble().clamp(0, resolvedMaxY),
                  ),
              ],
              isCurved: true,
              preventCurveOverShooting: true,
              color: secondaryColor,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(show: showDots),
              belowBarData: BarAreaData(
                show: true,
                color: secondaryColor.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 220),
      ),
    );
  }

  LineTooltipItem? _buildTooltipItem({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required LineBarSpot spot,
    required bool isFirst,
  }) {
    final index = spot.x.toInt();
    if (index < 0 || index >= points.length) return null;
    final point = points[index];
    final isPrimary = spot.barIndex == 0;
    final label = isPrimary ? primaryLabel : secondaryLabel;
    final text = isFirst
        ? '${point.tooltipLabel}\n$label: ${CurrencyFormatter.formatVnd(spot.y)}'
        : '$label: ${CurrencyFormatter.formatVnd(spot.y)}';
    return LineTooltipItem(
      text,
      AppTypography.tabular(
        (theme.textTheme.labelSmall ?? const TextStyle()).copyWith(
          color: colorScheme.onInverseSurface,
        ),
      ),
    );
  }

  double _resolveSafeMaxY() {
    if (maxY != null && maxY! > 0) return maxY!;
    var highest = 0.0;
    for (final p in points) {
      if (p.primaryValue > highest) highest = p.primaryValue.toDouble();
      if (p.secondaryValue > highest) highest = p.secondaryValue.toDouble();
    }
    return highest <= 0 ? 1000.0 : highest * 1.2;
  }
}

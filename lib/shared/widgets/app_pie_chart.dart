import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_typography.dart';

/// Dữ liệu 1 lát cắt cho [AppPieChart].
class AppPieChartSlice {
  const AppPieChartSlice({
    required this.id,
    required this.label,
    required this.value,
    required this.color,
  });

  final String id;
  final String label;
  final num value;
  final Color color;
}

/// Biểu đồ tròn (Donut) dùng chung của SpendWise, dựng bằng `fl_chart`.
///
/// Không phụ thuộc feature cụ thể; mọi màu lấy từ caller / `Theme` / `AppSemanticColors`.
class AppPieChart extends StatelessWidget {
  const AppPieChart({
    super.key,
    required this.slices,
    this.selectedId,
    this.onSliceSelected,
    this.centerLabel,
    this.centerValue,
    this.size = 208,
  });

  final List<AppPieChartSlice> slices;
  final String? selectedId;
  final ValueChanged<String?>? onSliceSelected;
  final String? centerLabel;
  final String? centerValue;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final positiveSlices = slices.where((s) => s.value > 0).toList();
    final total = positiveSlices.fold<double>(
      0,
      (sum, slice) => sum + slice.value.toDouble(),
    );

    if (positiveSlices.isEmpty || total <= 0) {
      return SizedBox(height: size, width: size);
    }

    final baseRadius = size * 0.22;
    final centerSpaceRadius = size * 0.25;

    return SizedBox(
      height: size,
      width: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: centerSpaceRadius,
              startDegreeOffset: -90,
              pieTouchData: PieTouchData(
                enabled: onSliceSelected != null,
                touchCallback: (event, response) {
                  if (onSliceSelected == null) return;
                  if (event is! FlTapUpEvent) return;
                  final idx = response?.touchedSection?.touchedSectionIndex;
                  if (idx == null || idx < 0 || idx >= positiveSlices.length) {
                    onSliceSelected!(null);
                    return;
                  }
                  final tappedId = positiveSlices[idx].id;
                  onSliceSelected!(tappedId == selectedId ? null : tappedId);
                },
              ),
              sections: [
                for (final slice in positiveSlices)
                  PieChartSectionData(
                    value: slice.value.toDouble(),
                    color: slice.color,
                    radius: slice.id == selectedId ? baseRadius + 8 : baseRadius,
                    showTitle: false,
                    borderSide: slice.id == selectedId
                        ? BorderSide(color: colorScheme.surface, width: 2)
                        : BorderSide.none,
                  ),
              ],
            ),
            duration: const Duration(milliseconds: 220),
          ),
          if (centerLabel != null || centerValue != null)
            IgnorePointer(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: centerSpaceRadius * 1.85),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (centerLabel != null)
                      Text(
                        centerLabel!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    if (centerValue != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          centerValue!,
                          style: AppTypography.tabular(
                            (theme.textTheme.titleSmall ?? const TextStyle())
                                .copyWith(color: colorScheme.onSurface),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

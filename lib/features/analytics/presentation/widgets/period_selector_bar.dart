import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/analytics_period.dart';

/// Thanh chọn loại kỳ (`Tuần` / `Tháng` / `Năm`) và điều hướng `Kỳ trước` / `Kỳ sau`.
class PeriodSelectorBar extends StatelessWidget {
  const PeriodSelectorBar({
    super.key,
    required this.period,
    required this.onTypeChanged,
    required this.onPrevious,
    required this.onNext,
  });

  final AnalyticsPeriod period;
  final ValueChanged<AnalyticsPeriodType> onTypeChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final canGoNext = period.canGoNext();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<AnalyticsPeriodType>(
            segments: [
              for (final type in AnalyticsPeriodType.values)
                ButtonSegment<AnalyticsPeriodType>(
                  value: type,
                  label: Text(type.label),
                ),
            ],
            selected: {period.type},
            showSelectedIcon: false,
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) {
                onTypeChanged(selection.first);
              }
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              IconButton(
                tooltip: 'Kỳ trước',
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  period.label,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: 'Kỳ sau',
                onPressed: canGoNext ? onNext : null,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: canGoNext
                      ? colorScheme.onSurface
                      : colorScheme.onSurface.withValues(alpha: 0.38),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

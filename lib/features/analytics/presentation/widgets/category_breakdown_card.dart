import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../domain/analytics_chart_mapper.dart';
import '../../domain/analytics_chart_models.dart';

/// Card Pie/Donut chart cơ cấu theo danh mục (hỗ trợ chuyển đổi `Chi` / `Thu` và chú giải đầy đủ).
class CategoryBreakdownCard extends StatelessWidget {
  const CategoryBreakdownCard({
    super.key,
    required this.pieData,
    required this.pieType,
    required this.selectedSliceId,
    required this.onTypeChanged,
    required this.onSliceSelected,
  });

  final CategoryPieData pieData;
  final TransactionType pieType;
  final String? selectedSliceId;
  final ValueChanged<TransactionType> onTypeChanged;
  final ValueChanged<String?> onSliceSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final selectedSlice = _findSelectedSlice();
    final chartSlices = [
      for (final slice in pieData.chartSlices)
        AppPieChartSlice(
          id: slice.id,
          label: slice.label,
          value: slice.amount,
          color: _resolveColor(semantic, slice),
        ),
    ];

    final isExpense = pieType == TransactionType.expense;
    final centerLabel = selectedSlice?.label ?? (isExpense ? 'Tổng chi' : 'Tổng thu');
    final centerValue = selectedSlice != null
        ? CurrencyFormatter.formatCompactVnd(selectedSlice.amount)
        : CurrencyFormatter.formatCompactVnd(pieData.totalAmount);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Cơ cấu theo danh mục',
                style: theme.textTheme.titleLarge,
              ),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Chi'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Thu'),
                  ),
                ],
                selected: {pieType},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    onTypeChanged(selection.first);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (pieData.isEmpty)
            AppEmptyState(
              variant: AppEmptyStateVariant.inline,
              icon: Icons.pie_chart_outline_rounded,
              title: isExpense ? 'Chưa có khoản chi' : 'Chưa có khoản thu',
              description: isExpense
                  ? 'Không có giao dịch chi trong kỳ đang chọn.'
                  : 'Không có giao dịch thu trong kỳ đang chọn.',
            )
          else ...[
            Center(
              child: AppPieChart(
                slices: chartSlices,
                selectedId: selectedSliceId,
                onSliceSelected: onSliceSelected,
                centerLabel: centerLabel,
                centerValue: centerValue,
              ),
            ),
            if (selectedSlice != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: AppRadius.borderMedium,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _resolveColor(semantic, selectedSlice),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        selectedSlice.label,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${CurrencyFormatter.formatVnd(selectedSlice.amount)} (${formatPiePercentage(selectedSlice.percentage)})',
                      style: AppTypography.tabular(
                        (theme.textTheme.titleSmall ?? const TextStyle())
                            .copyWith(color: colorScheme.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            for (final item in pieData.legendItems)
              _LegendRow(
                slice: item,
                color: _resolveColor(semantic, item),
                isSelected: item.id == selectedSliceId,
                onTap: () => onSliceSelected(
                  item.id == selectedSliceId ? null : item.id,
                ),
              ),
          ],
        ],
      ),
    );
  }

  CategoryPieSlice? _findSelectedSlice() {
    if (selectedSliceId == null) return null;
    for (final s in pieData.chartSlices) {
      if (s.id == selectedSliceId) return s;
    }
    for (final s in pieData.legendItems) {
      if (s.id == selectedSliceId) return s;
    }
    return null;
  }

  Color _resolveColor(AppSemanticColors semantic, CategoryPieSlice slice) {
    if (slice.isOtherGroup) {
      return semantic.categoryColorAt(CategoryPieSlice.otherPaletteIndex);
    }
    if (slice.colorHex != null) {
      return semantic.categoryColorAt(ColorPicker.indexOfHex(slice.colorHex!));
    }
    return semantic.categoryColorAt(slice.paletteIndex);
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.slice,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final CategoryPieSlice slice;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: isSelected
          ? colorScheme.primary.withValues(alpha: 0.08)
          : Colors.transparent,
      borderRadius: AppRadius.borderSmall,
      child: InkWell(
        borderRadius: AppRadius.borderSmall,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    slice.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  formatPiePercentage(slice.percentage),
                  style: AppTypography.tabular(
                    (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  CurrencyFormatter.formatVnd(slice.amount),
                  style: AppTypography.tabular(
                    (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

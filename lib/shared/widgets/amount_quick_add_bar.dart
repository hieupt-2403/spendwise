import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/currency_formatter.dart';

/// Hàng nút gợi ý cộng dồn nhanh số tiền (`+10.000`, `+50.000`, `+100.000`, `+500.000`).
class AmountQuickAddBar extends StatelessWidget {
  const AmountQuickAddBar({
    super.key,
    required this.onIncrement,
    this.increments = const [10000, 50000, 100000, 500000],
    this.enabled = true,
  });

  final ValueChanged<int> onIncrement;
  final List<int> increments;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < increments.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: ActionChip(
                onPressed: enabled ? () => onIncrement(increments[i]) : null,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.borderFull,
                  side: BorderSide(color: colorScheme.outline),
                ),
                backgroundColor: colorScheme.surfaceContainerHighest,
                label: Text(
                  '+${CurrencyFormatter.formatVnd(increments[i], showSymbol: false)}',
                  style: AppTypography.tabular(
                    (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
                      color: enabled
                          ? colorScheme.primary
                          : colorScheme.onSurface.withValues(alpha: 0.38),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

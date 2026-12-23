import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';

/// Thẻ hiển thị Tổng số dư tài sản, nút ẩn/hiện số dư và CTA nhập nhanh.
class OverviewBalanceCard extends StatelessWidget {
  const OverviewBalanceCard({
    super.key,
    required this.totalAssets,
    required this.isHidden,
    required this.onToggleHidden,
    required this.onQuickAdd,
    this.onAiQuickEntry,
  });

  final int totalAssets;
  final bool isHidden;
  final VoidCallback onToggleHidden;
  final VoidCallback onQuickAdd;
  final VoidCallback? onAiQuickEntry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final isDesktop =
        ResponsiveBreakpoints.isDesktop(MediaQuery.sizeOf(context).width);

    final amountText = isHidden
        ? CurrencyFormatter.formatHidden()
        : CurrencyFormatter.formatVnd(totalAssets);
    final amountColor = !isHidden && totalAssets < 0
        ? semantic.danger
        : colorScheme.onSurface;

    final balanceStyle = isDesktop
        ? theme.textTheme.displayLarge
        : theme.textTheme.displayMedium;

    return AppCard(
      variant: AppCardVariant.elevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tổng số dư tài sản',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                tooltip: isHidden ? 'Hiện số dư' : 'Ẩn số dư',
                onPressed: onToggleHidden,
                icon: Icon(
                  isHidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amountText,
              style: AppTypography.tabular(
                (balanceStyle ?? const TextStyle()).copyWith(
                  color: amountColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton(
                label: 'Nhập nhanh',
                icon: Icons.add_rounded,
                variant: AppButtonVariant.primary,
                onPressed: onQuickAdd,
              ),
              if (onAiQuickEntry != null)
                AppButton(
                  label: 'Nhập AI',
                  icon: Icons.auto_awesome_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: onAiQuickEntry,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

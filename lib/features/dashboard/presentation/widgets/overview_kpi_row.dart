import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../transactions/domain/transaction_filter.dart';

/// Hàng 3 KPI tháng hiện tại: Thu, Chi và Chênh lệch thu–chi.
class OverviewKpiRow extends StatelessWidget {
  const OverviewKpiRow({
    super.key,
    required this.summary,
    required this.isHidden,
  });

  final TransactionSummary summary;
  final bool isHidden;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);
    final net = summary.netCashFlow;

    final netColor = net > 0
        ? semantic.income
        : (net < 0 ? semantic.expense : colorScheme.onSurface);
    final netIcon = net > 0
        ? Icons.trending_up_rounded
        : (net < 0 ? Icons.trending_down_rounded : Icons.trending_flat_rounded);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 460;
        final incomeCard = _KpiTile(
          label: 'Thu tháng này',
          valueText: isHidden
              ? CurrencyFormatter.formatHidden()
              : CurrencyFormatter.formatVnd(
                  summary.totalIncome,
                  signMode: AmountSignMode.income,
                ),
          color: semantic.income,
          icon: Icons.south_west_rounded,
        );
        final expenseCard = _KpiTile(
          label: 'Chi tháng này',
          valueText: isHidden
              ? CurrencyFormatter.formatHidden()
              : CurrencyFormatter.formatVnd(
                  summary.totalExpense,
                  signMode: AmountSignMode.expense,
                ),
          color: semantic.expense,
          icon: Icons.north_east_rounded,
        );
        final netCard = _KpiTile(
          label: 'Chênh lệch thu–chi',
          valueText: isHidden
              ? CurrencyFormatter.formatHidden()
              : CurrencyFormatter.formatVnd(
                  net,
                  signMode: AmountSignMode.auto,
                ),
          color: netColor,
          icon: netIcon,
        );

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: incomeCard),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: expenseCard),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              netCard,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: incomeCard),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: expenseCard),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: netCard),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.valueText,
    required this.color,
    required this.icon,
  });

  final String label;
  final String valueText;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppCard(
      variant: AppCardVariant.tinted,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              valueText,
              style: AppTypography.tabular(
                (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

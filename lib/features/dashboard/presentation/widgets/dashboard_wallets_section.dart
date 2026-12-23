import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../wallets/domain/wallet_model.dart';

/// Khu vực hiển thị thẻ các ví đang hoạt động trên tab Tổng quan.
class DashboardWalletsSection extends StatelessWidget {
  const DashboardWalletsSection({
    super.key,
    required this.wallets,
    required this.isHidden,
    required this.onManageWallets,
    required this.onCreateWallet,
    required this.onWalletTap,
  });

  final List<WalletWithBalance> wallets;
  final bool isHidden;
  final VoidCallback onManageWallets;
  final VoidCallback onCreateWallet;
  final ValueChanged<WalletWithBalance> onWalletTap;

  @override
  Widget build(BuildContext context) {
    final isMobile =
        ResponsiveBreakpoints.isMobile(MediaQuery.sizeOf(context).width);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: 'Ví của bạn',
          actionLabel: 'Quản lý ví',
          onAction: onManageWallets,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (wallets.isEmpty)
          AppCard(
            variant: AppCardVariant.tinted,
            child: AppEmptyState(
              variant: AppEmptyStateVariant.inline,
              icon: Icons.account_balance_wallet_outlined,
              title: 'Chưa có ví nào',
              description:
                  'Tạo ví đầu tiên để bắt đầu theo dõi số dư và ghi chép chi tiêu.',
              actionLabel: 'Tạo ví',
              onAction: onCreateWallet,
            ),
          )
        else if (isMobile)
          SizedBox(
            height: 116,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: wallets.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, index) => SizedBox(
                width: 176,
                child: _WalletPreviewCard(
                  item: wallets[index],
                  isHidden: isHidden,
                  onTap: () => onWalletTap(wallets[index]),
                ),
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 520 ? 2 : 1;
              final itemWidth = (constraints.maxWidth -
                      (columns - 1) * AppSpacing.md) /
                  columns;
              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final item in wallets)
                    SizedBox(
                      width: itemWidth,
                      child: _WalletPreviewCard(
                        item: item,
                        isHidden: isHidden,
                        onTap: () => onWalletTap(item),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _WalletPreviewCard extends StatelessWidget {
  const _WalletPreviewCard({
    required this.item,
    required this.isHidden,
    required this.onTap,
  });

  final WalletWithBalance item;
  final bool isHidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final wallet = item.wallet;
    final colorIndex = ColorPicker.indexOfHex(wallet.colorHex);
    final balance = item.currentBalance;
    final balanceColor = !isHidden && balance < 0
        ? semantic.danger
        : colorScheme.onSurface;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              CategoryIcon(
                icon: AppIconRegistry.resolve(wallet.iconKey),
                colorIndex: colorIndex,
                size: CategoryIconSize.small,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  wallet.name,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              isHidden
                  ? CurrencyFormatter.formatHidden()
                  : CurrencyFormatter.formatVnd(balance),
              style: AppTypography.tabular(
                (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
                  color: balanceColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            wallet.type.label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

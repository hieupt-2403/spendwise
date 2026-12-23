import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/dashboard_wallets_section.dart';
import '../widgets/overview_balance_card.dart';
import '../widgets/overview_kpi_row.dart';
import '../widgets/recent_transactions_section.dart';

/// Màn hình tab Tổng quan (`/`) — responsive 1 cột (Mobile) và 2 cột (Tablet/Desktop).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalAssetsAsync = ref.watch(totalAssetsProvider);
    final walletsAsync = ref.watch(walletsProvider);
    final summaryAsync = ref.watch(currentMonthSummaryProvider);
    final recentAsync = ref.watch(dashboardRecentTransactionsProvider);
    final allWalletsMapAsync = ref.watch(allWalletsMapProvider);
    final allCategoriesMapAsync = ref.watch(allCategoriesMapProvider);
    final isHidden = ref.watch(privacyBalanceHiddenProvider);

    final hasError = totalAssetsAsync.hasError ||
        walletsAsync.hasError ||
        summaryAsync.hasError ||
        recentAsync.hasError;

    if (hasError) {
      return AppErrorView(
        title: 'Không thể tải tổng quan',
        message: 'Đã xảy ra lỗi khi đọc dữ liệu cục bộ. Vui lòng thử lại.',
        onRetry: () {
          ref.invalidate(walletsProvider);
          ref.invalidate(archivedWalletsProvider);
          ref.invalidate(currentMonthDateRangeProvider);
          ref.invalidate(recentTransactionsProvider);
        },
      );
    }

    final isLoading = totalAssetsAsync.isLoading ||
        walletsAsync.isLoading ||
        summaryAsync.isLoading ||
        recentAsync.isLoading;

    if (isLoading) {
      return const AppLoading(
        variant: AppLoadingVariant.inline,
        message: 'Đang tải tổng quan...',
      );
    }

    final totalAssets = totalAssetsAsync.value ?? 0;
    final wallets = walletsAsync.value ?? const [];
    final summary = summaryAsync.value!;
    final recent = recentAsync.value ?? const [];
    final walletsMap = allWalletsMapAsync.value ?? const {};
    final categoriesMap = allCategoriesMapAsync.value ?? const {};

    final balanceSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverviewBalanceCard(
          totalAssets: totalAssets,
          isHidden: isHidden,
          onToggleHidden: () =>
              ref.read(privacyBalanceHiddenProvider.notifier).toggle(),
          onQuickAdd: () => context.push(AppRoutes.transactionNewPath()),
          onAiQuickEntry: () =>
              context.push(AppRoutes.aiAssistantPath(tab: 'nlp')),
        ),
        const SizedBox(height: AppSpacing.md),
        OverviewKpiRow(summary: summary, isHidden: isHidden),
        const SizedBox(height: AppSpacing.xl),
        DashboardWalletsSection(
          wallets: wallets,
          isHidden: isHidden,
          onManageWallets: () => context.push(AppRoutes.wallets),
          onCreateWallet: () => context.push(AppRoutes.walletNew),
          onWalletTap: (_) => context.push(AppRoutes.wallets),
        ),
      ],
    );

    final recentSection = RecentTransactionsSection(
      transactions: recent,
      walletsMap: walletsMap,
      categoriesMap: categoriesMap,
      onSeeAll: () => context.go(AppRoutes.transactions),
      onAddTransaction: () => context.push(AppRoutes.transactionNewPath()),
      onTransactionTap: (tx) =>
          context.push(AppRoutes.transactionDetailPath(tx.id)),
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = !ResponsiveBreakpoints.isMobile(constraints.maxWidth);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              96,
            ),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: balanceSection),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(flex: 5, child: recentSection),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      balanceSection,
                      const SizedBox(height: AppSpacing.xl),
                      recentSection,
                    ],
                  ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.transactionNewPath()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm'),
      ),
    );
  }
}

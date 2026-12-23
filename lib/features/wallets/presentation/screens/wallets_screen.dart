import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/wallet_model.dart';
import '../providers/wallet_providers.dart';
import '../widgets/total_assets_card.dart';
import '../widgets/wallet_list_tile.dart';

enum _WalletViewFilter { active, archived }

/// Màn hình Quản lý Đa ví: Tổng tài sản, kéo thả sắp xếp, lưu trữ/khôi phục và xóa mềm.
class WalletsScreen extends ConsumerStatefulWidget {
  const WalletsScreen({super.key});

  @override
  ConsumerState<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends ConsumerState<WalletsScreen> {
  _WalletViewFilter _filter = _WalletViewFilter.active;

  Future<void> _handleAction(
    WalletWithBalance item,
    WalletTileAction action,
  ) async {
    final wallet = item.wallet;
    final controller = ref.read(walletControllerProvider.notifier);

    switch (action) {
      case WalletTileAction.edit:
        context.push(AppRoutes.walletEditPath(wallet.id));
      case WalletTileAction.archive:
        final confirmed = await AppDialog.show(
          context,
          title: 'Lưu trữ ví "${wallet.name}"?',
          message:
              'Ví sẽ ẩn khỏi danh sách đang hoạt động và không còn cộng vào Tổng tài sản. Bạn có thể khôi phục lại bất cứ lúc nào.',
          confirmLabel: 'Lưu trữ',
        );
        if (confirmed != true || !mounted) return;
        final res = await controller.archiveWallet(wallet.id);
        if (!mounted) return;
        res.when(
          success: (_) => AppSnackbar.show(
            context,
            message: 'Đã lưu trữ ví "${wallet.name}".',
            type: AppSnackbarType.success,
          ),
          failure: (e) => AppSnackbar.show(
            context,
            message: e.message,
            type: AppSnackbarType.error,
          ),
        );
      case WalletTileAction.restore:
        final res = await controller.restoreWallet(wallet.id);
        if (!mounted) return;
        res.when(
          success: (_) => AppSnackbar.show(
            context,
            message: 'Đã khôi phục ví "${wallet.name}".',
            type: AppSnackbarType.success,
          ),
          failure: (e) => AppSnackbar.show(
            context,
            message: e.message,
            type: AppSnackbarType.error,
          ),
        );
      case WalletTileAction.delete:
        if (item.hasTransactions) {
          final switchToArchive = await AppDialog.show(
            context,
            title: 'Không thể xóa ví',
            message:
                'Ví "${wallet.name}" đã có giao dịch liên kết nên không thể xóa để bảo toàn lịch sử tài chính. Bạn có muốn Lưu trữ ví này thay thế?',
            confirmLabel: 'Lưu trữ ví',
          );
          if (switchToArchive == true && mounted) {
            await _handleAction(item, WalletTileAction.archive);
          }
          return;
        }
        final confirmed = await AppDialog.show(
          context,
          title: 'Xóa ví "${wallet.name}"?',
          message: 'Ví chưa có giao dịch nào và sẽ bị xóa khỏi danh sách của bạn.',
          variant: AppDialogVariant.destructive,
          confirmLabel: 'Xóa ví',
        );
        if (confirmed != true || !mounted) return;
        final res = await controller.deleteWallet(wallet.id);
        if (!mounted) return;
        res.when(
          success: (_) => AppSnackbar.show(
            context,
            message: 'Đã xóa ví "${wallet.name}".',
            type: AppSnackbarType.success,
          ),
          failure: (e) => AppSnackbar.show(
            context,
            message: e.message,
            type: AppSnackbarType.error,
          ),
        );
    }
  }

  Future<void> _openCreateWallet(int activeCount) async {
    if (activeCount >= WalletConstraints.maxActiveWallets) {
      AppSnackbar.show(
        context,
        message:
            'Đã đạt giới hạn tối đa ${WalletConstraints.maxActiveWallets} ví đang hoạt động. Vui lòng lưu trữ hoặc xóa bớt ví trước khi thêm mới.',
        type: AppSnackbarType.warning,
      );
      return;
    }
    context.push(AppRoutes.walletNew);
  }

  @override
  Widget build(BuildContext context) {
    final activeAsync = ref.watch(walletsProvider);
    final archivedAsync = ref.watch(archivedWalletsProvider);
    final totalAssetsAsync = ref.watch(totalAssetsProvider);
    final activeCount = activeAsync.value?.length ?? 0;

    final currentAsync = _filter == _WalletViewFilter.active
        ? activeAsync
        : archivedAsync;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý ví'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: IconButton(
              tooltip: 'Thêm ví mới',
              onPressed: () => _openCreateWallet(activeCount),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      floatingActionButton: _filter == _WalletViewFilter.active
          ? FloatingActionButton.extended(
              onPressed: () => _openCreateWallet(activeCount),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Thêm ví'),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ResponsiveBreakpoints.maxFormWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  totalAssetsAsync.when(
                    data: (total) => TotalAssetsCard(
                      totalAssets: total,
                      activeWalletCount: activeCount,
                    ),
                    loading: () => const AppLoading(
                      variant: AppLoadingVariant.skeleton,
                      skeletonCount: 1,
                      skeletonHeight: 96,
                    ),
                    error: (_, _) => AppErrorView(
                      variant: AppErrorViewVariant.banner,
                      message: 'Không thể tính tổng tài sản lúc này.',
                      onRetry: () => ref.invalidate(walletsProvider),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SegmentedButton<_WalletViewFilter>(
                    segments: const [
                      ButtonSegment<_WalletViewFilter>(
                        value: _WalletViewFilter.active,
                        label: Text('Đang hoạt động'),
                        icon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      ButtonSegment<_WalletViewFilter>(
                        value: _WalletViewFilter.archived,
                        label: Text('Đã lưu trữ'),
                        icon: Icon(Icons.archive_outlined),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        setState(() => _filter = selection.first);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Expanded(
                    child: currentAsync.when(
                      loading: () => const AppLoading(
                        variant: AppLoadingVariant.skeleton,
                        skeletonCount: 3,
                      ),
                      error: (_, _) => SingleChildScrollView(
                        child: AppErrorView(
                          message:
                              'Không thể tải danh sách ví. Vui lòng thử lại.',
                          onRetry: () {
                            ref.invalidate(walletsProvider);
                            ref.invalidate(archivedWalletsProvider);
                          },
                        ),
                      ),
                      data: (items) {
                        if (items.isEmpty) {
                          return SingleChildScrollView(
                            child: _filter == _WalletViewFilter.active
                                ? AppEmptyState(
                                    icon: Icons.account_balance_wallet_outlined,
                                    title: 'Chưa có ví nào',
                                    description:
                                        'Tạo ví đầu tiên để theo dõi số dư tiền mặt, tài khoản ngân hàng hoặc ví điện tử của bạn.',
                                    actionLabel: 'Tạo ví đầu tiên',
                                    variant: AppEmptyStateVariant.inline,
                                    onAction: () => _openCreateWallet(activeCount),
                                  )
                                : const AppEmptyState(
                                    icon: Icons.archive_outlined,
                                    title: 'Chưa có ví đã lưu trữ',
                                    description:
                                        'Các ví bạn lưu trữ sẽ xuất hiện tại đây và có thể khôi phục bất cứ lúc nào.',
                                    variant: AppEmptyStateVariant.inline,
                                  ),
                          );
                        }

                        if (_filter == _WalletViewFilter.archived) {
                          return ListView.separated(
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.md),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return WalletListTile(
                                item: item,
                                onTap: () => _handleAction(
                                  item,
                                  WalletTileAction.edit,
                                ),
                                onAction: (action) =>
                                    _handleAction(item, action),
                              );
                            },
                          );
                        }

                        return ReorderableListView.builder(
                          buildDefaultDragHandles: false,
                          itemCount: items.length,
                          onReorderItem: (oldIndex, newIndex) async {
                            final mutable = List<WalletWithBalance>.from(items);
                            final moved = mutable.removeAt(oldIndex);
                            mutable.insert(newIndex, moved);
                            final res = await ref
                                .read(walletControllerProvider.notifier)
                                .reorderWallets(
                                  mutable.map((e) => e.wallet.id).toList(),
                                );
                            if (!context.mounted) return;
                            res.when(
                              success: (_) {},
                              failure: (e) => AppSnackbar.show(
                                context,
                                message: e.message,
                                type: AppSnackbarType.error,
                              ),
                            );
                          },
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return Padding(
                              key: ValueKey(item.wallet.id),
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: WalletListTile(
                                item: item,
                                reorderIndex: index,
                                onTap: () => _handleAction(
                                  item,
                                  WalletTileAction.edit,
                                ),
                                onAction: (action) =>
                                    _handleAction(item, action),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

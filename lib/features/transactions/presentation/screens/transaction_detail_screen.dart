import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../domain/transaction_model.dart';
import '../providers/transaction_providers.dart';
import '../widgets/receipt_image_preview.dart';

/// Màn hình chi tiết một giao dịch kèm thao tác Sửa và Xóa mềm có xác nhận.
class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  final String transactionId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    TransactionModel tx,
  ) async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Xóa giao dịch?',
      message: tx.isTransfer
          ? 'Giao dịch chuyển khoản sẽ bị xóa và số dư cả hai ví sẽ được hoàn lại.'
          : 'Giao dịch này sẽ bị xóa và số dư ví sẽ được hoàn lại.',
      variant: AppDialogVariant.destructive,
      confirmLabel: 'Xóa',
    );
    if (confirmed != true || !context.mounted) return;

    // Soft delete giữ nguyên file ảnh để bảo toàn đồng bộ / khôi phục ở module `001`.
    final result = await ref
        .read(transactionControllerProvider.notifier)
        .deleteTransaction(tx.id);

    if (!context.mounted) return;
    result.when(
      success: (_) {
        AppSnackbar.show(
          context,
          message: 'Đã xóa giao dịch.',
          type: AppSnackbarType.success,
        );
        if (context.canPop()) {
          context.pop(true);
        } else {
          context.go(AppRoutes.transactions);
        }
      },
      failure: (error) => AppSnackbar.show(
        context,
        message: error.message,
        type: AppSnackbarType.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionByIdProvider(transactionId));
    final walletsMap = ref.watch(allWalletsMapProvider).value ?? const {};
    final categoriesMap = ref.watch(allCategoriesMapProvider).value ?? const {};
    final controllerState = ref.watch(transactionControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết giao dịch'),
      ),
      body: txAsync.when(
        loading: () => const AppLoading(message: 'Đang tải chi tiết...'),
        error: (error, _) => AppErrorView(
          title: 'Không tải được giao dịch',
          message: error.toString(),
          onRetry: () => ref.invalidate(transactionByIdProvider(transactionId)),
        ),
        data: (tx) {
          if (tx == null) {
            return AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Không tìm thấy giao dịch',
              description: 'Giao dịch này không tồn tại hoặc đã bị xóa.',
              actionLabel: 'Về danh sách',
              onAction: () => context.go(AppRoutes.transactions),
            );
          }

          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final semantic = AppSemanticColors.of(context);

          final amountColor = switch (tx.type) {
            TransactionType.income => semantic.income,
            TransactionType.expense => semantic.expense,
            TransactionType.transfer => semantic.transfer,
          };

          final signMode = switch (tx.type) {
            TransactionType.income => AmountSignMode.income,
            TransactionType.expense => AmountSignMode.expense,
            TransactionType.transfer => AmountSignMode.none,
          };

          final sourceWallet = walletsMap[tx.walletId];
          final targetWallet =
              tx.toWalletId != null ? walletsMap[tx.toWalletId!] : null;
          final category =
              tx.categoryId != null ? categoriesMap[tx.categoryId!] : null;

          final walletLabel = sourceWallet == null
              ? 'Ví đã xóa'
              : sourceWallet.wallet.isArchived
                  ? '${sourceWallet.wallet.name} (Đã lưu trữ)'
                  : sourceWallet.wallet.name;

          final toWalletLabel = targetWallet == null
              ? 'Ví đích đã xóa'
              : targetWallet.wallet.isArchived
                  ? '${targetWallet.wallet.name} (Đã lưu trữ)'
                  : targetWallet.wallet.name;

          final categoryLabel = category == null
              ? 'Khác'
              : category.isArchived
                  ? '${category.name} (Đã lưu trữ)'
                  : category.name;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      child: Column(
                        children: [
                          CategoryIcon(
                            icon: tx.isTransfer
                                ? Icons.swap_horiz_rounded
                                : AppIconRegistry.resolve(
                                    category?.iconKey ?? 'category',
                                  ),
                            colorIndex: tx.isTransfer
                                ? 9
                                : ColorPicker.indexOfHex(
                                    category?.colorHex ?? '#475569',
                                  ),
                            size: CategoryIconSize.large,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            tx.type.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            CurrencyFormatter.formatVnd(
                              tx.amount,
                              signMode: signMode,
                            ),
                            style: AppTypography.tabular(
                              (theme.textTheme.displaySmall ??
                                      const TextStyle())
                                  .copyWith(color: amountColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        children: [
                          _DetailRow(
                            label: tx.isTransfer ? 'Ví nguồn' : 'Ví',
                            value: walletLabel,
                          ),
                          if (tx.isTransfer) ...[
                            const Divider(height: AppSpacing.lg),
                            _DetailRow(
                              label: 'Ví đích',
                              value: toWalletLabel,
                            ),
                          ] else ...[
                            const Divider(height: AppSpacing.lg),
                            _DetailRow(
                              label: 'Danh mục',
                              value: categoryLabel,
                            ),
                          ],
                          const Divider(height: AppSpacing.lg),
                          _DetailRow(
                            label: 'Thời gian',
                            value: DateFormatter.formatDateTime(
                              tx.occurredAt.toLocal(),
                            ),
                          ),
                          const Divider(height: AppSpacing.lg),
                          _DetailRow(
                            label: 'Nguồn nhập',
                            value: tx.source.label,
                          ),
                          if (tx.note != null && tx.note!.isNotEmpty) ...[
                            const Divider(height: AppSpacing.lg),
                            _DetailRow(
                              label: 'Ghi chú',
                              value: tx.note!,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (tx.hasAttachment) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Ảnh hóa đơn',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ReceiptImagePreview(
                              pathOrDataUri: tx.attachmentPath!,
                              height: 220,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Xóa',
                            variant: AppButtonVariant.danger,
                            isLoading: controllerState.isLoading,
                            onPressed: controllerState.isLoading
                                ? null
                                : () => _confirmDelete(context, ref, tx),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppButton(
                            label: 'Sửa',
                            onPressed: controllerState.isLoading
                                ? null
                                : () => context.push(
                                      AppRoutes.transactionEditPath(tx.id),
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.titleSmall,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

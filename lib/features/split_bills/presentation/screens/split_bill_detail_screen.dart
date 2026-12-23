import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../providers/split_bill_providers.dart';

/// Chi tiết hóa đơn chia tiền nhóm (`/split-bills/:id`).
class SplitBillDetailScreen extends ConsumerWidget {
  const SplitBillDetailScreen({super.key, required this.billId});

  final String billId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final billAsync = ref.watch(splitBillByIdProvider(billId));
    final participantsAsync = ref.watch(splitBillParticipantsProvider(billId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết chia tiền'),
        actions: [
          if (billAsync.value != null)
            IconButton(
              tooltip: 'Xóa hóa đơn',
              onPressed: () => _confirmDelete(context, ref),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: billAsync.when(
        loading: () => const AppLoading(variant: AppLoadingVariant.inline),
        error: (_, _) => AppErrorView(
          title: 'Không thể tải hóa đơn',
          message: 'Đã xảy ra lỗi khi đọc dữ liệu cục bộ.',
          onRetry: () => ref.invalidate(splitBillByIdProvider(billId)),
        ),
        data: (bill) {
          if (bill == null) {
            return AppEmptyState(
              icon: Icons.groups_outlined,
              title: 'Không tìm thấy hóa đơn',
              description: 'Hóa đơn này có thể đã bị xóa.',
              actionLabel: 'Quay lại',
              onAction: () => context.pop(),
            );
          }

          final participants = participantsAsync.value ?? const [];
          final paidTotal = participants
              .where((p) => p.isPaid)
              .fold<int>(0, (sum, p) => sum + p.shareAmount);
          final unpaidTotal = bill.totalAmount - paidTotal;

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ResponsiveBreakpoints.maxFormWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(bill.title, style: theme.textTheme.headlineSmall),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          DateFormatter.formatShortDate(bill.occurredAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          CurrencyFormatter.formatVnd(bill.totalAmount),
                          style: AppTypography.tabular(
                            theme.textTheme.displaySmall ?? const TextStyle(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.lg,
                          children: [
                            Text(
                              'Đã thu: ${CurrencyFormatter.formatVnd(paidTotal)}',
                              style: AppTypography.tabular(
                                (theme.textTheme.bodySmall ?? const TextStyle())
                                    .copyWith(color: semantic.success),
                              ),
                            ),
                            Text(
                              'Còn thiếu: ${CurrencyFormatter.formatVnd(unpaidTotal)}',
                              style: AppTypography.tabular(
                                (theme.textTheme.bodySmall ?? const TextStyle())
                                    .copyWith(
                                  color: unpaidTotal > 0
                                      ? semantic.warning
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AppSectionHeader(title: 'Danh sách thành viên'),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Column(
                      children: [
                        for (var i = 0; i < participants.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              color: colorScheme.outlineVariant,
                            ),
                          CheckboxListTile(
                            value: participants[i].isPaid,
                            title: Text(participants[i].name),
                            subtitle: Text(
                              participants[i].isPaid
                                  ? 'Đã thanh toán'
                                  : 'Chưa thanh toán',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: participants[i].isPaid
                                    ? semantic.success
                                    : semantic.warning,
                              ),
                            ),
                            secondary: Text(
                              CurrencyFormatter.formatVnd(
                                participants[i].shareAmount,
                              ),
                              style: AppTypography.tabular(
                                theme.textTheme.titleSmall ?? const TextStyle(),
                              ),
                            ),
                            onChanged: (checked) {
                              if (checked == null) return;
                              ref
                                  .read(splitBillControllerProvider.notifier)
                                  .toggleParticipantPaid(
                                    participantId: participants[i].id,
                                    isPaid: checked,
                                  );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Xóa hóa đơn?',
      message: 'Hóa đơn chia tiền này sẽ bị xóa khỏi danh sách.',
      confirmLabel: 'Xóa',
      variant: AppDialogVariant.destructive,
    );
    if (confirmed != true || !context.mounted) return;
    await ref
        .read(splitBillControllerProvider.notifier)
        .deleteSplitBill(billId);
    if (context.mounted) context.pop();
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../providers/split_bill_providers.dart';
import '../widgets/split_bill_form_sheet.dart';

/// Danh sách các hóa đơn chia tiền nhóm (`/split-bills`).
class SplitBillsScreen extends ConsumerWidget {
  const SplitBillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final billsAsync = ref.watch(splitBillsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Chia tiền nhóm')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveBreakpoints.maxFormWidth,
          ),
          child: billsAsync.when(
            loading: () => const AppLoading(variant: AppLoadingVariant.inline),
            error: (_, _) => AppErrorView(
              title: 'Không thể tải danh sách',
              message: 'Đã xảy ra lỗi khi đọc dữ liệu cục bộ.',
              onRetry: () => ref.invalidate(splitBillsProvider),
            ),
            data: (bills) {
              if (bills.isEmpty) {
                return AppEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'Chưa có hóa đơn chia tiền',
                  description:
                      'Tạo hóa đơn để tự động chia đều chi phí đi ăn, du lịch cùng bạn bè.',
                  actionLabel: 'Tạo hóa đơn',
                  onAction: () => SplitBillFormSheet.show(context),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  96,
                ),
                itemCount: bills.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final bill = bills[index];
                  return AppCard(
                    onTap: () => context.push(
                      AppRoutes.splitBillDetailPath(bill.id),
                    ),
                    child: Row(
                      children: [
                        const CategoryIcon(
                          icon: Icons.groups_rounded,
                          colorIndex: 4,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bill.title,
                                style: theme.textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                DateFormatter.formatShortDate(bill.occurredAt),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatVnd(bill.totalAmount),
                          style: AppTypography.tabular(
                            theme.textTheme.titleSmall ?? const TextStyle(),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => SplitBillFormSheet.show(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tạo hóa đơn'),
      ),
    );
  }
}

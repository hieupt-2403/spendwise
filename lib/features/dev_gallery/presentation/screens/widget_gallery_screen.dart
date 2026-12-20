import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';

/// Màn hình Widget Gallery để cả nhóm kiểm tra bằng mắt mọi Shared Widget.
class WidgetGalleryScreen extends ConsumerStatefulWidget {
  const WidgetGalleryScreen({super.key});

  @override
  ConsumerState<WidgetGalleryScreen> createState() =>
      _WidgetGalleryScreenState();
}

class _WidgetGalleryScreenState extends ConsumerState<WidgetGalleryScreen> {
  int _previewNavIndex = 0;
  bool _isRetryingError = false;
  final _searchController = TextEditingController();
  final _amountController = TextEditingController(text: '1.250.000');

  @override
  void dispose() {
    _searchController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Widget Gallery'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Chuyển sang Light mode' : 'Chuyển sang Dark mode',
            onPressed: () {
              final next = themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
              ref.read(themeModeProvider.notifier).setThemeMode(next);
            },
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ResponsiveBreakpoints.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _GallerySection(
                    title: '1. Color Tokens & Palette',
                    child: AppCard(
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _ColorSwatchChip(
                            label: 'Primary',
                            color: theme.colorScheme.primary,
                          ),
                          _ColorSwatchChip(
                            label: 'Secondary',
                            color: theme.colorScheme.secondary,
                          ),
                          _ColorSwatchChip(
                            label: 'Income',
                            color: semantic.income,
                          ),
                          _ColorSwatchChip(
                            label: 'Expense',
                            color: semantic.expense,
                          ),
                          _ColorSwatchChip(
                            label: 'Transfer',
                            color: semantic.transfer,
                          ),
                          _ColorSwatchChip(
                            label: 'Warning',
                            color: semantic.warning,
                          ),
                          _ColorSwatchChip(
                            label: 'Danger',
                            color: semantic.danger,
                          ),
                          _ColorSwatchChip(
                            label: 'Success',
                            color: semantic.success,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _GallerySection(
                    title: '2. AppButton (Variants & States)',
                    child: AppCard(
                      child: Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          AppButton(
                            label: 'Primary',
                            icon: Icons.add_rounded,
                            onPressed: () => AppSnackbar.show(
                              context,
                              message: 'Đã bấm Primary button',
                              type: AppSnackbarType.success,
                            ),
                          ),
                          AppButton(
                            label: 'Secondary',
                            variant: AppButtonVariant.secondary,
                            onPressed: () {},
                          ),
                          AppButton(
                            label: 'Text',
                            variant: AppButtonVariant.text,
                            onPressed: () {},
                          ),
                          AppButton(
                            label: 'Danger',
                            variant: AppButtonVariant.danger,
                            icon: Icons.delete_outline_rounded,
                            onPressed: () => AppDialog.show(
                              context,
                              title: 'Xóa giao dịch?',
                              message:
                                  'Thao tác này không thể hoàn tác sau khi xác nhận.',
                              variant: AppDialogVariant.destructive,
                              confirmLabel: 'Xóa',
                            ),
                          ),
                          const AppButton(
                            label: 'Disabled',
                            onPressed: null,
                          ),
                          AppButton(
                            label: 'Loading',
                            isLoading: true,
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                  _GallerySection(
                    title: '3. AppCard (Elevated, Tinted, Interactive, Loading)',
                    child: Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        SizedBox(
                          width: 260,
                          child: AppCard(
                            child: Text(
                              'Elevated Card (mặc định)',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: AppCard(
                            variant: AppCardVariant.tinted,
                            child: Text(
                              'Tinted Card (surfaceVariant)',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: AppCard(
                            variant: AppCardVariant.interactive,
                            onTap: () => AppSnackbar.show(
                              context,
                              message: 'Đã chạm Interactive Card',
                            ),
                            child: Text(
                              'Interactive Card (chạm thử)',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 260,
                          child: AppCard(
                            isLoading: true,
                            child: Text(
                              'Card Loading State',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _GallerySection(
                    title: '4. AppTextField & AppAmountField',
                    child: AppCard(
                      child: Column(
                        children: [
                          const AppTextField(
                            label: 'Ghi chú (singleLine)',
                            hint: 'Ví dụ: Ăn trưa cùng nhóm',
                            prefixIcon: Icons.edit_note_rounded,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _searchController,
                            variant: AppTextFieldVariant.search,
                            hint: 'Tìm kiếm giao dịch...',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const AppTextField(
                            label: 'Trạng thái lỗi',
                            errorText: 'Vui lòng nhập nội dung hợp lệ',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const AppTextField(
                            label: 'Trạng thái vô hiệu hóa',
                            hint: 'Không thể chỉnh sửa',
                            enabled: false,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppAmountField(
                            controller: _amountController,
                            label: 'Số tiền chi (compact)',
                            flowKind: AmountFlowKind.expense,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppAmountField(
                            controller: _amountController,
                            label: 'Số tiền thu (hero)',
                            variant: AppAmountFieldVariant.hero,
                            flowKind: AmountFlowKind.income,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _GallerySection(
                    title: '5. AppProgressBar (Mốc < 80%, 80–99%, >= 100%)',
                    child: AppCard(
                      child: Column(
                        children: [
                          const AppProgressBar(
                            label: 'Ăn uống (An toàn 55%)',
                            progress: 0.55,
                            spentAmount: 1100000,
                            limitAmount: 2000000,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const AppProgressBar(
                            label: 'Di chuyển (Cảnh báo 85%)',
                            progress: 0.85,
                            spentAmount: 850000,
                            limitAmount: 1000000,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const AppProgressBar(
                            label: 'Mua sắm (Vượt hạn mức 120%)',
                            progress: 1.20,
                            spentAmount: 2400000,
                            limitAmount: 2000000,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const AppProgressBar(
                            progress: 0.4,
                            variant: AppProgressBarVariant.compact,
                            isLoading: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  _GallerySection(
                    title: '6. CategoryIcon (10 danh mục mặc định)',
                    child: AppCard(
                      child: Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          for (var i = 0; i < DefaultCategory.values.length; i++)
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CategoryIcon.fromDefault(
                                  DefaultCategory.values[i],
                                  size: CategoryIconSize.medium,
                                  isSelected: i == 0,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  DefaultCategory.values[i].label,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  _GallerySection(
                    title: '7. TransactionTile (Standard, Compact, AI Draft)',
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        children: [
                          TransactionTile(
                            title: 'Ăn uống',
                            note: 'Cơm trưa văn phòng',
                            amount: 55000,
                            kind: TransactionKind.expense,
                            date: DateTime.now(),
                            categoryIcon: DefaultCategory.food.icon,
                            categoryColorIndex: DefaultCategory.food.paletteIndex,
                            onTap: () {},
                          ),
                          const Divider(),
                          TransactionTile(
                            title: 'Lương tháng 12',
                            note: 'Chuyển khoản ngân hàng',
                            amount: 18500000,
                            kind: TransactionKind.income,
                            date: DateTime.now().subtract(
                              const Duration(days: 1),
                            ),
                            categoryIcon: DefaultCategory.salary.icon,
                            categoryColorIndex:
                                DefaultCategory.salary.paletteIndex,
                            variant: TransactionTileVariant.compact,
                            onTap: () {},
                          ),
                          const Divider(),
                          TransactionTile(
                            title: 'Mua sắm',
                            note: 'Hóa đơn siêu thị',
                            amount: 420000,
                            kind: TransactionKind.expense,
                            date: DateTime.now(),
                            categoryIcon: DefaultCategory.shopping.icon,
                            categoryColorIndex:
                                DefaultCategory.shopping.paletteIndex,
                            variant: TransactionTileVariant.aiDraft,
                            onDeleteAction: () {},
                            onTap: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                  _GallerySection(
                    title: '8. AppSectionHeader, AppEmptyState, AppLoading, AppErrorView',
                    child: Column(
                      children: [
                        AppCard(
                          child: Column(
                            children: [
                              AppSectionHeader(
                                title: 'Giao dịch gần đây',
                                subtitle:
                                    'Số tiền dùng tabular: ${CurrencyFormatter.formatVnd(1250000, signMode: AmountSignMode.income)}',
                                actionLabel: 'Xem tất cả',
                                onAction: () {},
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                AppTypography.tabular(
                                  theme.textTheme.titleLarge ??
                                      const TextStyle(),
                                ).fontFeatures.toString(),
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              const AppEmptyState(
                                title: 'Chưa có giao dịch hôm nay',
                                description:
                                    'Nhấn + để ghi nhanh hoặc quét hóa đơn bằng AI.',
                                variant: AppEmptyStateVariant.inline,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const AppCard(
                          child: Column(
                            children: [
                              AppLoading(
                                variant: AppLoadingVariant.inline,
                                message: 'Đang đồng bộ dữ liệu...',
                              ),
                              SizedBox(height: AppSpacing.md),
                              AppLoading(
                                variant: AppLoadingVariant.skeleton,
                                skeletonCount: 2,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppCard(
                          child: Column(
                            children: [
                              AppErrorView(
                                variant: AppErrorViewVariant.banner,
                                message:
                                    'Mất kết nối mạng. Bạn vẫn có thể xem dữ liệu ngoại tuyến.',
                                isRetrying: _isRetryingError,
                                onRetry: () {
                                  setState(
                                    () => _isRetryingError = !_isRetryingError,
                                  );
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                              AppErrorView(
                                message:
                                    'Không thể kết nối máy chủ AI lúc này. Vui lòng thử lại.',
                                onRetry: () {},
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _GallerySection(
                    title: '9. AppSnackbar, AppDialog & AppBottomNav Preview',
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              AppButton(
                                label: 'Snackbar Success',
                                variant: AppButtonVariant.secondary,
                                onPressed: () => AppSnackbar.show(
                                  context,
                                  message: 'Đã lưu giao dịch thành công.',
                                  type: AppSnackbarType.success,
                                  actionLabel: 'Hoàn tác',
                                  onAction: () {},
                                ),
                              ),
                              AppButton(
                                label: 'Snackbar Warning',
                                variant: AppButtonVariant.secondary,
                                onPressed: () => AppSnackbar.show(
                                  context,
                                  message: 'Ngân sách Ăn uống đã đạt 85%.',
                                  type: AppSnackbarType.warning,
                                ),
                              ),
                              AppButton(
                                label: 'Snackbar Error',
                                variant: AppButtonVariant.secondary,
                                onPressed: () => AppSnackbar.show(
                                  context,
                                  message:
                                      'Không thể tải dữ liệu. Vui lòng thử lại.',
                                  type: AppSnackbarType.error,
                                ),
                              ),
                              AppButton(
                                label: 'Dialog Confirm',
                                variant: AppButtonVariant.secondary,
                                onPressed: () => AppDialog.show(
                                  context,
                                  title: 'Xác nhận lưu',
                                  message:
                                      'Bạn muốn lưu giao dịch do AI trích xuất?',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: NavigationBar(
                              selectedIndex: _previewNavIndex,
                              onDestinationSelected: (index) => setState(
                                () => _previewNavIndex = index,
                              ),
                              destinations: const [
                                NavigationDestination(
                                  icon: Icon(Icons.dashboard_outlined),
                                  selectedIcon: Icon(Icons.dashboard_rounded),
                                  label: 'Tổng quan',
                                ),
                                NavigationDestination(
                                  icon: Icon(Icons.receipt_long_outlined),
                                  selectedIcon:
                                      Icon(Icons.receipt_long_rounded),
                                  label: 'Giao dịch',
                                ),
                                NavigationDestination(
                                  icon: Icon(Icons.pie_chart_outline_rounded),
                                  selectedIcon: Icon(Icons.pie_chart_rounded),
                                  label: 'Thống kê',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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

class _GallerySection extends StatelessWidget {
  const _GallerySection({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(title: title),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _ColorSwatchChip extends StatelessWidget {
  const _ColorSwatchChip({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: CircleAvatar(backgroundColor: color),
      label: Text(label),
    );
  }
}

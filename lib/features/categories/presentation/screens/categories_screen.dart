import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/category_model.dart';
import '../providers/category_providers.dart';
import '../widgets/category_list_tile.dart';

enum _CategoryViewFilter { active, archived }

/// Màn hình Quản lý Danh mục Thu/Chi: 2 tab Chi / Thu và bộ lọc Đã lưu trữ.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  _CategoryViewFilter _filter = _CategoryViewFilter.active;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  CategoryType get _currentType =>
      _tabController.index == 0 ? CategoryType.expense : CategoryType.income;

  Future<void> _handleAction(
    CategoryModel category,
    CategoryTileAction action,
  ) async {
    final controller = ref.read(categoryControllerProvider.notifier);

    switch (action) {
      case CategoryTileAction.edit:
        context.push(AppRoutes.categoryEditPath(category.id));
      case CategoryTileAction.archive:
        final confirmed = await AppDialog.show(
          context,
          title: 'Ẩn danh mục "${category.name}"?',
          message:
              'Danh mục sẽ không còn xuất hiện trong danh sách đang hoạt động nhưng lịch sử giao dịch vẫn được giữ nguyên. Bạn có thể khôi phục tại mục Đã lưu trữ.',
          confirmLabel: 'Ẩn',
        );
        if (confirmed != true || !mounted) return;
        final res = await controller.archiveCategory(category.id);
        if (!mounted) return;
        res.when(
          success: (_) => AppSnackbar.show(
            context,
            message: 'Đã ẩn danh mục "${category.name}".',
            type: AppSnackbarType.success,
          ),
          failure: (e) => AppSnackbar.show(
            context,
            message: e.message,
            type: AppSnackbarType.error,
          ),
        );
      case CategoryTileAction.restore:
        final res = await controller.restoreCategory(category.id);
        if (!mounted) return;
        res.when(
          success: (_) => AppSnackbar.show(
            context,
            message: 'Đã khôi phục danh mục "${category.name}".',
            type: AppSnackbarType.success,
          ),
          failure: (e) => AppSnackbar.show(
            context,
            message: e.message,
            type: AppSnackbarType.error,
          ),
        );
      case CategoryTileAction.delete:
        final hasTx = await ref
            .read(categoryRepositoryProvider)
            .hasTransactions(category.id);
        if (!mounted) return;
        if (hasTx) {
          final shouldArchive = await AppDialog.show(
            context,
            title: 'Không thể xóa danh mục',
            message:
                'Danh mục "${category.name}" đã có giao dịch liên kết nên không thể xóa để bảo toàn lịch sử. Bạn có muốn Ẩn (lưu trữ) thay thế?',
            confirmLabel: 'Ẩn danh mục',
          );
          if (shouldArchive == true && mounted) {
            await _handleAction(category, CategoryTileAction.archive);
          }
          return;
        }
        final confirmed = await AppDialog.show(
          context,
          title: 'Xóa danh mục "${category.name}"?',
          message: 'Danh mục chưa có giao dịch nào và sẽ bị xóa khỏi danh sách.',
          variant: AppDialogVariant.destructive,
          confirmLabel: 'Xóa',
        );
        if (confirmed != true || !mounted) return;
        final res = await controller.deleteCategory(category.id);
        if (!mounted) return;
        res.when(
          success: (_) => AppSnackbar.show(
            context,
            message: 'Đã xóa danh mục "${category.name}".',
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

  void _openCreateCategory() {
    context.push(AppRoutes.categoryNewPath(_currentType.dbValue));
  }

  @override
  Widget build(BuildContext context) {
    final expenseAsync = ref.watch(expenseCategoriesProvider);
    final incomeAsync = ref.watch(incomeCategoriesProvider);
    final archivedAsync = ref.watch(archivedCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Danh mục thu/chi'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: IconButton(
              tooltip: 'Thêm danh mục',
              onPressed: _openCreateCategory,
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Chi'),
            Tab(text: 'Thu'),
          ],
        ),
      ),
      floatingActionButton: _filter == _CategoryViewFilter.active
          ? FloatingActionButton.extended(
              onPressed: _openCreateCategory,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Thêm danh mục'),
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
                  SegmentedButton<_CategoryViewFilter>(
                    segments: const [
                      ButtonSegment<_CategoryViewFilter>(
                        value: _CategoryViewFilter.active,
                        label: Text('Đang hoạt động'),
                        icon: Icon(Icons.category_outlined),
                      ),
                      ButtonSegment<_CategoryViewFilter>(
                        value: _CategoryViewFilter.archived,
                        label: Text('Đã lưu trữ'),
                        icon: Icon(Icons.visibility_off_outlined),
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
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildTabContent(
                          type: CategoryType.expense,
                          activeAsync: expenseAsync,
                          archivedAsync: archivedAsync,
                        ),
                        _buildTabContent(
                          type: CategoryType.income,
                          activeAsync: incomeAsync,
                          archivedAsync: archivedAsync,
                        ),
                      ],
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

  Widget _buildTabContent({
    required CategoryType type,
    required AsyncValue<List<CategoryModel>> activeAsync,
    required AsyncValue<List<CategoryModel>> archivedAsync,
  }) {
    final targetAsync = _filter == _CategoryViewFilter.active
        ? activeAsync
        : archivedAsync.whenData(
            (list) => list.where((c) => c.type == type).toList(),
          );

    return targetAsync.when(
      loading: () => const AppLoading(
        variant: AppLoadingVariant.skeleton,
        skeletonCount: 4,
      ),
      error: (_, _) => SingleChildScrollView(
        child: AppErrorView(
          message: 'Không thể tải danh sách danh mục. Vui lòng thử lại.',
          onRetry: () {
            ref.invalidate(expenseCategoriesProvider);
            ref.invalidate(incomeCategoriesProvider);
            ref.invalidate(archivedCategoriesProvider);
          },
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return SingleChildScrollView(
            child: _filter == _CategoryViewFilter.active
                ? AppEmptyState(
                    icon: Icons.category_outlined,
                    title: 'Chưa có danh mục nào',
                    description:
                        'Tạo danh mục tùy chỉnh để phân loại giao dịch ${type.label.toLowerCase()} rõ ràng hơn.',
                    actionLabel: 'Tạo danh mục',
                    variant: AppEmptyStateVariant.inline,
                    onAction: _openCreateCategory,
                  )
                : AppEmptyState(
                    icon: Icons.visibility_off_outlined,
                    title: 'Chưa có danh mục đã lưu trữ',
                    description:
                        'Các danh mục ${type.label.toLowerCase()} bạn ẩn sẽ xuất hiện tại đây.',
                    variant: AppEmptyStateVariant.inline,
                  ),
          );
        }

        final onlyProtectedOther = _filter == _CategoryViewFilter.active &&
            items.length == 1 &&
            items.first.isProtectedOther;

        return ListView.separated(
          itemCount: items.length + (onlyProtectedOther ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            if (index >= items.length) {
              return AppEmptyState(
                icon: Icons.add_circle_outline_rounded,
                title: 'Chỉ còn danh mục "Khác"',
                description:
                    'Bạn đã ẩn các danh mục khác. Tạo danh mục tùy chỉnh hoặc khôi phục từ mục Đã lưu trữ.',
                actionLabel: 'Tạo danh mục mới',
                variant: AppEmptyStateVariant.inline,
                onAction: _openCreateCategory,
              );
            }
            final category = items[index];
            return CategoryListTile(
              category: category,
              onTap: () => _handleAction(category, CategoryTileAction.edit),
              onAction: (action) => _handleAction(category, action),
            );
          },
        );
      },
    );
  }
}

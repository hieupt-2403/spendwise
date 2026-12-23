import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/category_model.dart';
import '../providers/category_providers.dart';

/// Màn hình tạo mới hoặc chỉnh sửa danh mục Thu/Chi.
class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({
    super.key,
    this.categoryId,
    this.initialType = CategoryType.expense,
  });

  final String? categoryId;
  final CategoryType initialType;

  bool get isEditing => categoryId != null;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  late CategoryType _selectedType;
  String _selectedIconKey = 'local_cafe';
  String _selectedColorHex = ColorPicker.hexPalette.first;
  bool _initializedFromExisting = false;
  bool _isSaving = false;
  bool _hasTransactions = false;
  bool _checkedTransactions = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _populateFromCategory(CategoryModel category) {
    if (_initializedFromExisting) return;
    _initializedFromExisting = true;
    _nameController.text = category.name;
    _selectedType = category.type;
    _selectedIconKey = category.iconKey;
    _selectedColorHex = category.colorHex;
    if (!_checkedTransactions) {
      _checkedTransactions = true;
      ref
          .read(categoryRepositoryProvider)
          .hasTransactions(category.id)
          .then((hasTx) {
        if (mounted) {
          setState(() => _hasTransactions = hasTx);
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    final controller = ref.read(categoryControllerProvider.notifier);

    final result = widget.isEditing
        ? await controller.updateCategory(
            id: widget.categoryId!,
            name: _nameController.text,
            colorHex: _selectedColorHex,
            iconKey: _selectedIconKey,
            type: _selectedType,
          )
        : await controller.createCategory(
            name: _nameController.text,
            type: _selectedType,
            colorHex: _selectedColorHex,
            iconKey: _selectedIconKey,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    result.when(
      success: (_) {
        AppSnackbar.show(
          context,
          message: widget.isEditing
              ? 'Đã cập nhật danh mục.'
              : 'Đã tạo danh mục mới thành công.',
          type: AppSnackbarType.success,
        );
        context.pop();
      },
      failure: (error) {
        AppSnackbar.show(
          context,
          message: error.message,
          type: AppSnackbarType.error,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditing ? 'Chỉnh sửa danh mục' : 'Tạo danh mục mới';

    if (!widget.isEditing) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _buildFormBody(
          context,
          lockType: false,
          lockTypeReason: null,
        ),
      );
    }

    final categoryAsync = ref.watch(categoryByIdProvider(widget.categoryId!));
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: categoryAsync.when(
        loading: () => const AppLoading(
          variant: AppLoadingVariant.inline,
          message: 'Đang tải thông tin danh mục...',
        ),
        error: (_, _) => AppErrorView(
          message: 'Không thể tải thông tin danh mục. Vui lòng thử lại.',
          onRetry: () =>
              ref.invalidate(categoryByIdProvider(widget.categoryId!)),
        ),
        data: (category) {
          if (category == null) {
            return AppEmptyState(
              icon: Icons.category_outlined,
              title: 'Không tìm thấy danh mục',
              description: 'Danh mục có thể đã bị xóa hoặc không còn tồn tại.',
              actionLabel: 'Quay lại',
              onAction: () => context.pop(),
            );
          }
          _populateFromCategory(category);
          final lockType = category.isDefault || _hasTransactions;
          final reason = category.isDefault
              ? 'Không thể đổi loại thu/chi của danh mục mặc định.'
              : (_hasTransactions
                  ? 'Không thể đổi loại thu/chi vì danh mục đã có giao dịch liên kết.'
                  : null);
          return _buildFormBody(
            context,
            lockType: lockType,
            lockTypeReason: reason,
          );
        },
      ),
    );
  }

  Widget _buildFormBody(
    BuildContext context, {
    required bool lockType,
    required String? lockTypeReason,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ResponsiveBreakpoints.maxFormWidth,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppTextField(
                          controller: _nameController,
                          label: 'Tên danh mục',
                          hint: 'Ví dụ: Cà phê, Thú cưng, Freelance',
                          prefixIcon: Icons.label_outline_rounded,
                          enabled: !_isSaving,
                          validator: (value) {
                            final trimmed = (value ?? '').trim();
                            if (trimmed.isEmpty) {
                              return 'Vui lòng nhập tên danh mục.';
                            }
                            if (trimmed.length >
                                CategoryConstraints.maxNameLength) {
                              return 'Tên danh mục tối đa ${CategoryConstraints.maxNameLength} ký tự.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Loại danh mục',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SegmentedButton<CategoryType>(
                          segments: const [
                            ButtonSegment<CategoryType>(
                              value: CategoryType.expense,
                              label: Text('Chi'),
                              icon: Icon(Icons.remove_circle_outline_rounded),
                            ),
                            ButtonSegment<CategoryType>(
                              value: CategoryType.income,
                              label: Text('Thu'),
                              icon: Icon(Icons.add_circle_outline_rounded),
                            ),
                          ],
                          selected: {_selectedType},
                          onSelectionChanged: (_isSaving || lockType)
                              ? null
                              : (selection) {
                                  if (selection.isNotEmpty) {
                                    setState(
                                      () => _selectedType = selection.first,
                                    );
                                  }
                                },
                        ),
                        if (lockTypeReason != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            lockTypeReason,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Màu nhận diện', style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.md),
                        ColorPicker(
                          selectedColorHex: _selectedColorHex,
                          enabled: !_isSaving,
                          onSelected: (hex) =>
                              setState(() => _selectedColorHex = hex),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text('Biểu tượng', style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.md),
                        IconPicker(
                          selectedIconKey: _selectedIconKey,
                          icons: AppIconRegistry.categoryIcons,
                          accentColorHex: _selectedColorHex,
                          enabled: !_isSaving,
                          onSelected: (key) =>
                              setState(() => _selectedIconKey = key),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: widget.isEditing ? 'Lưu thay đổi' : 'Tạo danh mục',
                    isFullWidth: true,
                    isLoading: _isSaving,
                    onPressed: _submit,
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

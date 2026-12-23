import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../domain/budget_model.dart';
import '../providers/budget_providers.dart';

/// Bottom sheet tạo mới hoặc chỉnh sửa hạn mức ngân sách tháng.
class BudgetFormSheet extends ConsumerStatefulWidget {
  const BudgetFormSheet({
    super.key,
    required this.month,
    this.existing,
  });

  final DateTime month;
  final BudgetModel? existing;

  static Future<bool?> show(
    BuildContext context, {
    required DateTime month,
    BudgetModel? existing,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(
        maxWidth: ResponsiveBreakpoints.maxFormWidth,
      ),
      builder: (_) => BudgetFormSheet(month: month, existing: existing),
    );
  }

  @override
  ConsumerState<BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends ConsumerState<BudgetFormSheet> {
  late final TextEditingController _amountController;
  String? _categoryId;
  int _amount = 0;
  String? _errorText;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _categoryId = existing.categoryId;
      _amount = existing.amountLimit;
      final formatted = CurrencyFormatter.formatVnd(
        existing.amountLimit,
        showSymbol: false,
      );
      _amountController = TextEditingController.fromValue(
        TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
          composing: TextRange.empty,
        ),
      );
    } else {
      _amountController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickCategory(List<CategoryModel> categories) async {
    final picked = await EntityPickerBottomSheet.showSingle<CategoryModel>(
      context: context,
      title: 'Chọn danh mục chi',
      options: [
        for (final c in categories)
          EntityPickerOption<CategoryModel>(
            value: c,
            title: c.name,
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(c.iconKey),
              colorIndex: ColorPicker.indexOfHex(c.colorHex),
              size: CategoryIconSize.small,
            ),
          ),
      ],
      selectedValue: categories.where((c) => c.id == _categoryId).firstOrNull,
      emptyTitle: 'Chưa có danh mục chi',
      emptyDescription: 'Hãy tạo danh mục chi trong Cài đặt > Danh mục.',
    );
    if (picked != null && mounted) {
      setState(() {
        _categoryId = picked.id;
        _errorText = null;
      });
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_isEditing && (_categoryId == null || _categoryId!.isEmpty)) {
      setState(() => _errorText = 'Vui lòng chọn danh mục chi.');
      return;
    }
    if (_amount <= 0) {
      setState(() => _errorText = 'Vui lòng nhập hạn mức lớn hơn 0.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final notifier = ref.read(budgetControllerProvider.notifier);
    final result = _isEditing
        ? await notifier.updateBudget(
            id: widget.existing!.id,
            amountLimit: _amount,
          )
        : await notifier.createBudget(
            categoryId: _categoryId!,
            amountLimit: _amount,
            month: widget.month,
          );

    if (!mounted) return;
    result.when(
      success: (_) => Navigator.of(context).pop(true),
      failure: (error) {
        setState(() {
          _errorText = error.message;
          _isSaving = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expenseCategories =
        ref.watch(expenseCategoriesProvider).value ?? const [];
    final allCategories =
        ref.watch(allCategoriesMapProvider).value ?? const {};
    final selectedCategory =
        _categoryId == null ? null : allCategories[_categoryId];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isEditing ? 'Sửa hạn mức ngân sách' : 'Tạo ngân sách tháng',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            variant: AppCardVariant.tinted,
            onTap: _isEditing || _isSaving
                ? null
                : () => _pickCategory(expenseCategories),
            child: Row(
              children: [
                if (selectedCategory != null)
                  CategoryIcon(
                    icon: AppIconRegistry.resolve(selectedCategory.iconKey),
                    colorIndex:
                        ColorPicker.indexOfHex(selectedCategory.colorHex),
                    size: CategoryIconSize.small,
                  )
                else
                  const Icon(Icons.category_outlined),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    selectedCategory?.name ?? 'Chọn danh mục chi',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                if (!_isEditing) const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppAmountField(
            controller: _amountController,
            label: 'Hạn mức tháng (VND)',
            variant: AppAmountFieldVariant.hero,
            flowKind: AmountFlowKind.expense,
            enabled: !_isSaving,
            errorText: _errorText,
            onAmountChanged: (val) {
              setState(() {
                _amount = val;
                _errorText = null;
              });
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: _isEditing ? 'Lưu thay đổi' : 'Tạo ngân sách',
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

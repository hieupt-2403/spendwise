import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/goal_model.dart';
import '../providers/goal_providers.dart';

/// Bottom sheet tạo / sửa mục tiêu tiết kiệm (tái sử dụng `IconPicker` & `ColorPicker`).
class GoalFormSheet extends ConsumerStatefulWidget {
  const GoalFormSheet({super.key, this.existing});

  final SavingGoalModel? existing;

  static Future<bool?> show(BuildContext context, {SavingGoalModel? existing}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(
        maxWidth: ResponsiveBreakpoints.maxFormWidth,
      ),
      builder: (_) => GoalFormSheet(existing: existing),
    );
  }

  @override
  ConsumerState<GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends ConsumerState<GoalFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  int _targetAmount = 0;
  DateTime? _targetDate;
  String _iconKey = 'savings';
  String _colorHex = '#0F766E';
  String? _errorText;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final g = widget.existing;
    _nameController = TextEditingController(text: g?.name ?? '');
    if (g != null) {
      _targetAmount = g.targetAmount;
      _targetDate = g.targetDate?.toLocal();
      _iconKey = g.iconKey;
      _colorHex = g.colorHex;
      final formatted = CurrencyFormatter.formatVnd(
        g.targetAmount,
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
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now.add(const Duration(days: 30)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 20),
      helpText: 'Chọn hạn mục tiêu (tùy chọn)',
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final notifier = ref.read(goalControllerProvider.notifier);
    final result = _isEditing
        ? await notifier.updateGoal(
            id: widget.existing!.id,
            name: _nameController.text,
            targetAmount: _targetAmount,
            targetDate: _targetDate,
            iconKey: _iconKey,
            colorHex: _colorHex,
          )
        : await notifier.createGoal(
            name: _nameController.text,
            targetAmount: _targetAmount,
            targetDate: _targetDate,
            iconKey: _iconKey,
            colorHex: _colorHex,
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
    return SingleChildScrollView(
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
            _isEditing ? 'Sửa mục tiêu tiết kiệm' : 'Tạo mục tiêu tiết kiệm',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _nameController,
            label: 'Tên mục tiêu',
            hint: 'Ví dụ: Mua laptop, Du lịch Đà Lạt...',
            enabled: !_isSaving,
          ),
          const SizedBox(height: AppSpacing.md),
          AppAmountField(
            controller: _amountController,
            label: 'Số tiền mục tiêu (VND)',
            flowKind: AmountFlowKind.income,
            enabled: !_isSaving,
            onAmountChanged: (v) => setState(() {
              _targetAmount = v;
              _errorText = null;
            }),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            variant: AppCardVariant.tinted,
            onTap: _isSaving ? null : _pickDate,
            child: Row(
              children: [
                const Icon(Icons.event_outlined),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    _targetDate == null
                        ? 'Hạn mục tiêu (tùy chọn)'
                        : 'Hạn: ${DateFormatter.formatShortDate(_targetDate!)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                if (_targetDate != null)
                  IconButton(
                    tooltip: 'Bỏ ngày',
                    onPressed: () => setState(() => _targetDate = null),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Màu sắc', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          ColorPicker(
            selectedColorHex: _colorHex,
            enabled: !_isSaving,
            onSelected: (hex) => setState(() => _colorHex = hex),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Biểu tượng', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          IconPicker(
            selectedIconKey: _iconKey,
            icons: AppIconRegistry.categoryIcons,
            accentColorHex: _colorHex,
            enabled: !_isSaving,
            onSelected: (key) => setState(() => _iconKey = key),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: _isEditing ? 'Lưu thay đổi' : 'Tạo mục tiêu',
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../domain/transaction_filter.dart';
import '../../domain/transaction_model.dart';

/// Bottom sheet lọc đa điều kiện (khoảng ngày, loại, ví, danh mục, khoảng số tiền).
class TransactionFilterSheet extends ConsumerStatefulWidget {
  const TransactionFilterSheet({
    super.key,
    required this.initialFilter,
  });

  final TransactionFilter initialFilter;

  static Future<TransactionFilter?> show(
    BuildContext context, {
    required TransactionFilter initialFilter,
  }) {
    return showModalBottomSheet<TransactionFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TransactionFilterSheet(initialFilter: initialFilter),
    );
  }

  @override
  ConsumerState<TransactionFilterSheet> createState() =>
      _TransactionFilterSheetState();
}

class _TransactionFilterSheetState
    extends ConsumerState<TransactionFilterSheet> {
  late DateRangePreset _datePreset;
  DateTime? _startDate;
  DateTime? _endDate;
  late Set<TransactionType> _types;
  late Set<String> _walletIds;
  late Set<String> _categoryIds;
  late final TextEditingController _minController;
  late final TextEditingController _maxController;

  String? _dateError;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilter;
    _datePreset = f.datePreset;
    _startDate = f.startDate;
    _endDate = f.endDate;
    _types = Set<TransactionType>.from(f.types);
    _walletIds = Set<String>.from(f.walletIds);
    _categoryIds = Set<String>.from(f.categoryIds);
    _minController = TextEditingController(
      text: f.minAmount == null ? '' : f.minAmount.toString(),
    );
    _maxController = TextEditingController(
      text: f.maxAmount == null ? '' : f.maxAmount.toString(),
    );
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomDate({required bool isStart}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = (isStart ? _startDate : _endDate) ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(today) ? today : initial,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: isStart ? 'Chọn từ ngày' : 'Chọn đến ngày',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _datePreset = DateRangePreset.custom;
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
      _dateError = null;
    });
  }

  Future<void> _pickWallets() async {
    final walletsMap = ref.read(allWalletsMapProvider).value ?? const {};
    final options = walletsMap.values
        .map(
          (w) => EntityPickerOption<String>(
            value: w.wallet.id,
            title: w.wallet.name,
            subtitle: w.wallet.type.label,
            badgeText: w.wallet.isArchived ? 'Đã lưu trữ' : null,
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(w.wallet.iconKey),
              colorIndex: ColorPicker.indexOfHex(w.wallet.colorHex),
              size: CategoryIconSize.small,
            ),
          ),
        )
        .toList();

    final selected = await EntityPickerBottomSheet.showMultiple<String>(
      context: context,
      title: 'Chọn ví cần lọc',
      options: options,
      selectedValues: _walletIds,
    );
    if (selected != null && mounted) {
      setState(() => _walletIds = selected);
    }
  }

  Future<void> _pickCategories() async {
    final categoriesMap = ref.read(allCategoriesMapProvider).value ?? const {};
    final options = categoriesMap.values
        .map(
          (c) => EntityPickerOption<String>(
            value: c.id,
            title: c.name,
            badgeText: c.isArchived ? 'Đã lưu trữ' : null,
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(c.iconKey),
              colorIndex: ColorPicker.indexOfHex(c.colorHex),
              size: CategoryIconSize.small,
            ),
          ),
        )
        .toList();

    final selected = await EntityPickerBottomSheet.showMultiple<String>(
      context: context,
      title: 'Chọn danh mục cần lọc',
      options: options,
      selectedValues: _categoryIds,
    );
    if (selected != null && mounted) {
      setState(() => _categoryIds = selected);
    }
  }

  void _apply() {
    String? dateErr;
    String? amountErr;

    if (_datePreset == DateRangePreset.custom &&
        _startDate != null &&
        _endDate != null) {
      final startDay = DateTime(_startDate!.year, _startDate!.month, _startDate!.day);
      final endDay = DateTime(_endDate!.year, _endDate!.month, _endDate!.day);
      if (startDay.isAfter(endDay)) {
        dateErr = 'Ngày bắt đầu không được lớn hơn ngày kết thúc.';
      }
    }

    final minText = _minController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final maxText = _maxController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final minVal = minText.isEmpty ? null : int.tryParse(minText);
    final maxVal = maxText.isEmpty ? null : int.tryParse(maxText);

    if (minVal != null && maxVal != null && minVal > maxVal) {
      amountErr = 'Số tiền tối thiểu không được lớn hơn số tiền tối đa.';
    }

    if (dateErr != null || amountErr != null) {
      setState(() {
        _dateError = dateErr;
        _amountError = amountErr;
      });
      return;
    }

    Navigator.of(context).pop(
      TransactionFilter(
        keyword: widget.initialFilter.keyword,
        datePreset: _datePreset,
        startDate: _datePreset == DateRangePreset.custom ? _startDate : null,
        endDate: _datePreset == DateRangePreset.custom ? _endDate : null,
        types: _types,
        walletIds: _walletIds,
        categoryIds: _categoryIds,
        minAmount: minVal,
        maxAmount: maxVal,
      ),
    );
  }

  void _reset() {
    setState(() {
      _datePreset = DateRangePreset.all;
      _startDate = null;
      _endDate = null;
      _types = {};
      _walletIds = {};
      _categoryIds = {};
      _minController.clear();
      _maxController.clear();
      _dateError = null;
      _amountError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Bộ lọc giao dịch', style: theme.textTheme.titleLarge),
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text('Đặt lại'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Khoảng thời gian', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final preset in DateRangePreset.values)
                          ChoiceChip(
                            label: Text(preset.label),
                            selected: _datePreset == preset,
                            onSelected: (_) => setState(() {
                              _datePreset = preset;
                              _dateError = null;
                            }),
                          ),
                      ],
                    ),
                    if (_datePreset == DateRangePreset.custom) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickCustomDate(isStart: true),
                              icon: const Icon(Icons.calendar_today_outlined),
                              label: Text(
                                _startDate == null
                                    ? 'Từ ngày'
                                    : DateFormatter.formatDate(_startDate!),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickCustomDate(isStart: false),
                              icon: const Icon(Icons.event_outlined),
                              label: Text(
                                _endDate == null
                                    ? 'Đến ngày'
                                    : DateFormatter.formatDate(_endDate!),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_dateError != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _dateError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),

                    Text('Loại giao dịch', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final type in TransactionType.values)
                          FilterChip(
                            label: Text(type.label),
                            selected: _types.contains(type),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _types.add(type);
                                } else {
                                  _types.remove(type);
                                }
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.account_balance_wallet_outlined),
                      title: const Text('Ví'),
                      subtitle: Text(
                        _walletIds.isEmpty
                            ? 'Tất cả ví'
                            : 'Đã chọn ${_walletIds.length} ví',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _pickWallets,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.category_outlined),
                      title: const Text('Danh mục'),
                      subtitle: Text(
                        _categoryIds.isEmpty
                            ? 'Tất cả danh mục'
                            : 'Đã chọn ${_categoryIds.length} danh mục',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _pickCategories,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    Text('Khoảng số tiền (VND)', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            controller: _minController,
                            label: 'Tối thiểu',
                            hint: '0',
                            keyboardType: TextInputType.number,
                            onChanged: (_) {
                              if (_amountError != null) {
                                setState(() => _amountError = null);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppTextField(
                            controller: _maxController,
                            label: 'Tối đa',
                            hint: 'Không giới hạn',
                            keyboardType: TextInputType.number,
                            onChanged: (_) {
                              if (_amountError != null) {
                                setState(() => _amountError = null);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    if (_amountError != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _amountError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Áp dụng bộ lọc',
              isFullWidth: true,
              onPressed: _apply,
            ),
          ],
        ),
      ),
    );
  }
}

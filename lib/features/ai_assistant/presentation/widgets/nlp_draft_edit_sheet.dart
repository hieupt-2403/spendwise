import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../domain/nlp_transaction_draft.dart';

/// Bottom sheet cho phép rà soát và chỉnh sửa chi tiết một [NlpTransactionDraft].
class NlpDraftEditSheet extends StatefulWidget {
  const NlpDraftEditSheet({
    super.key,
    required this.draft,
    required this.wallets,
    required this.categories,
  });

  final NlpTransactionDraft draft;
  final List<WalletWithBalance> wallets;
  final List<CategoryModel> categories;

  static Future<NlpTransactionDraft?> show(
    BuildContext context, {
    required NlpTransactionDraft draft,
    required List<WalletWithBalance> wallets,
    required List<CategoryModel> categories,
  }) {
    return showModalBottomSheet<NlpTransactionDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => NlpDraftEditSheet(
        draft: draft,
        wallets: wallets,
        categories: categories,
      ),
    );
  }

  @override
  State<NlpDraftEditSheet> createState() => _NlpDraftEditSheetState();
}

class _NlpDraftEditSheetState extends State<NlpDraftEditSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  late int _amount;
  String? _walletId;
  String? _toWalletId;
  String? _categoryId;
  late DateTime _occurredAt;

  String? _amountError;
  String? _walletError;
  String? _toWalletError;
  String? _categoryError;
  String? _noteError;

  @override
  void initState() {
    super.initState();
    _type = widget.draft.type;
    _amount = widget.draft.amount;
    _walletId = widget.draft.walletId ??
        (widget.wallets.isNotEmpty ? widget.wallets.first.wallet.id : null);
    _toWalletId = widget.draft.toWalletId;
    _categoryId = widget.draft.categoryId;
    final now = DateTime.now();
    final localOccurred = widget.draft.occurredAt.toLocal();
    _occurredAt = localOccurred.isAfter(now) ? now : localOccurred;

    _amountController = TextEditingController(
      text: _amount > 0
          ? CurrencyFormatter.formatInputDigits(_amount.toString())
          : '',
    );
    _noteController = TextEditingController(text: widget.draft.note);
    _syncDefaultsForType();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<CategoryModel> _categoriesForCurrentType() {
    final targetType = _type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    return widget.categories
        .where((c) => !c.isArchived && c.type == targetType)
        .toList();
  }

  void _syncDefaultsForType() {
    if (_type == TransactionType.transfer) {
      _categoryId = null;
      if (_toWalletId == null || _toWalletId == _walletId) {
        _toWalletId = null;
        for (final item in widget.wallets) {
          if (item.wallet.id != _walletId) {
            _toWalletId = item.wallet.id;
            break;
          }
        }
      }
      return;
    }

    _toWalletId = null;
    final matching = _categoriesForCurrentType();
    if (matching.isEmpty) {
      _categoryId = null;
      return;
    }
    final exists = matching.any((c) => c.id == _categoryId);
    if (!exists) {
      final defaultOtherId = _type == TransactionType.income
          ? kDefaultOtherIncomeCategoryId
          : kDefaultOtherExpenseCategoryId;
      final other = matching.where((c) => c.id == defaultOtherId).firstOrNull;
      _categoryId = other?.id ?? matching.first.id;
    }
  }

  WalletWithBalance? _findWallet(String? id) {
    if (id == null) return null;
    for (final item in widget.wallets) {
      if (item.wallet.id == id) return item;
    }
    return null;
  }

  CategoryModel? _findCategory(String? id) {
    if (id == null) return null;
    for (final cat in widget.categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  Future<void> _pickWallet({required bool isDestination}) async {
    final excludedId = isDestination ? _walletId : null;
    final available = widget.wallets
        .where((w) => excludedId == null || w.wallet.id != excludedId)
        .toList();

    final picked = await EntityPickerBottomSheet.showSingle<WalletWithBalance>(
      context: context,
      title: isDestination ? 'Chọn ví đích' : 'Chọn ví nguồn',
      selectedValue: _findWallet(isDestination ? _toWalletId : _walletId),
      emptyTitle: 'Không có ví khả dụng',
      emptyDescription: isDestination
          ? 'Cần ít nhất 2 ví hoạt động khác nhau cho giao dịch chuyển khoản.'
          : 'Vui lòng tạo ví trước khi lưu giao dịch.',
      options: [
        for (final item in available)
          EntityPickerOption<WalletWithBalance>(
            value: item,
            title: item.wallet.name,
            subtitle: item.wallet.type.label,
            trailingText: CurrencyFormatter.formatVnd(item.currentBalance),
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(item.wallet.iconKey),
              colorIndex: ColorPicker.indexOfHex(item.wallet.colorHex),
              size: CategoryIconSize.small,
            ),
          ),
      ],
    );

    if (picked == null || !mounted) return;
    setState(() {
      if (isDestination) {
        _toWalletId = picked.wallet.id;
        _toWalletError = null;
      } else {
        _walletId = picked.wallet.id;
        _walletError = null;
        if (_type == TransactionType.transfer && _toWalletId == _walletId) {
          _toWalletId = null;
        }
      }
    });
  }

  Future<void> _pickCategory() async {
    final matching = _categoriesForCurrentType();
    final picked = await EntityPickerBottomSheet.showSingle<CategoryModel>(
      context: context,
      title: 'Chọn danh mục',
      selectedValue: _findCategory(_categoryId),
      emptyTitle: 'Chưa có danh mục',
      emptyDescription: 'Không tìm thấy danh mục phù hợp.',
      options: [
        for (final cat in matching)
          EntityPickerOption<CategoryModel>(
            value: cat,
            title: cat.name,
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(cat.iconKey),
              colorIndex: ColorPicker.indexOfHex(cat.colorHex),
              size: CategoryIconSize.small,
            ),
          ),
      ],
    );

    if (picked == null || !mounted) return;
    setState(() {
      _categoryId = picked.id;
      _categoryError = null;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final safeInitial = _occurredAt.isAfter(now) ? now : _occurredAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: DateTime(2000, 1, 1),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      final candidate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
      _occurredAt = candidate.isAfter(now) ? now : candidate;
    });
  }

  void _submit() {
    final parsedAmount = CurrencyFormatter.parseVndInput(_amountController.text);
    final note = _noteController.text.trim();

    String? amountErr;
    String? walletErr;
    String? toWalletErr;
    String? categoryErr;
    String? noteErr;

    if (parsedAmount < TransactionConstraints.minAmount ||
        parsedAmount > TransactionConstraints.maxAmount) {
      amountErr = 'Số tiền hợp lệ từ 1 đến 999.999.999.999 ₫.';
    }
    if (_walletId == null || _walletId!.isEmpty) {
      walletErr = 'Vui lòng chọn ví.';
    }
    if (_type == TransactionType.transfer) {
      if (_toWalletId == null || _toWalletId!.isEmpty) {
        toWalletErr = 'Vui lòng chọn ví đích.';
      } else if (_toWalletId == _walletId) {
        toWalletErr = 'Ví đích phải khác ví nguồn.';
      }
    } else if (_categoryId == null || _categoryId!.isEmpty) {
      categoryErr = 'Vui lòng chọn danh mục.';
    }
    if (note.length > TransactionConstraints.maxNoteLength) {
      noteErr =
          'Ghi chú tối đa ${TransactionConstraints.maxNoteLength} ký tự.';
    }

    if (amountErr != null ||
        walletErr != null ||
        toWalletErr != null ||
        categoryErr != null ||
        noteErr != null) {
      setState(() {
        _amountError = amountErr;
        _walletError = walletErr;
        _toWalletError = toWalletErr;
        _categoryError = categoryErr;
        _noteError = noteErr;
      });
      return;
    }

    final now = DateTime.now();
    final safeOccurred = _occurredAt.isAfter(now) ? now : _occurredAt;
    final sourceWallet = _findWallet(_walletId);
    final targetWallet = _findWallet(_toWalletId);
    final matchedCategory = _findCategory(_categoryId);

    final updated = widget.draft.copyWith(
      type: _type,
      amount: parsedAmount,
      walletId: _walletId,
      toWalletId: _type == TransactionType.transfer ? _toWalletId : null,
      clearToWalletId: _type != TransactionType.transfer,
      categoryId: _type == TransactionType.transfer ? null : _categoryId,
      clearCategoryId: _type == TransactionType.transfer,
      occurredAt: safeOccurred,
      note: note,
      isSelected: true,
      matchedWalletName: sourceWallet?.wallet.name,
      matchedToWalletName: targetWallet?.wallet.name,
      clearMatchedToWalletName: _type != TransactionType.transfer,
      matchedCategoryName: matchedCategory?.name,
      clearMatchedCategoryName: _type == TransactionType.transfer,
    );

    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    final flowKind = switch (_type) {
      TransactionType.income => AmountFlowKind.income,
      TransactionType.expense => AmountFlowKind.expense,
      TransactionType.transfer => AmountFlowKind.transfer,
    };

    final sourceWallet = _findWallet(_walletId);
    final targetWallet = _findWallet(_toWalletId);
    final selectedCategory = _findCategory(_categoryId);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg + viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Chỉnh sửa bản nháp AI',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Chi'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Thu'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: TransactionType.transfer,
                    label: Text('Chuyển'),
                    icon: Icon(Icons.swap_horiz_rounded, size: 18),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  if (selection.isEmpty) return;
                  setState(() {
                    _type = selection.first;
                    _walletError = null;
                    _toWalletError = null;
                    _categoryError = null;
                    _syncDefaultsForType();
                  });
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              AppAmountField(
                controller: _amountController,
                label: 'Số tiền',
                flowKind: flowKind,
                errorText: _amountError,
                onAmountChanged: (value) {
                  setState(() {
                    _amount = value;
                    _amountError = null;
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _PickerRowTile(
                label: _type == TransactionType.transfer ? 'Ví nguồn' : 'Ví',
                valueText: sourceWallet?.wallet.name ?? 'Chọn ví',
                errorText: _walletError,
                leading: sourceWallet == null
                    ? const Icon(Icons.account_balance_wallet_outlined)
                    : CategoryIcon(
                        icon: AppIconRegistry.resolve(
                          sourceWallet.wallet.iconKey,
                        ),
                        colorIndex: ColorPicker.indexOfHex(
                          sourceWallet.wallet.colorHex,
                        ),
                        size: CategoryIconSize.small,
                      ),
                onTap: () => _pickWallet(isDestination: false),
              ),
              if (_type == TransactionType.transfer) ...[
                const SizedBox(height: AppSpacing.md),
                _PickerRowTile(
                  label: 'Ví đích',
                  valueText: targetWallet?.wallet.name ?? 'Chọn ví đích',
                  errorText: _toWalletError,
                  leading: targetWallet == null
                      ? const Icon(Icons.account_balance_wallet_outlined)
                      : CategoryIcon(
                          icon: AppIconRegistry.resolve(
                            targetWallet.wallet.iconKey,
                          ),
                          colorIndex: ColorPicker.indexOfHex(
                            targetWallet.wallet.colorHex,
                          ),
                          size: CategoryIconSize.small,
                        ),
                  onTap: () => _pickWallet(isDestination: true),
                ),
              ] else ...[
                const SizedBox(height: AppSpacing.md),
                _PickerRowTile(
                  label: 'Danh mục',
                  valueText: selectedCategory?.name ?? 'Chọn danh mục',
                  errorText: _categoryError,
                  leading: selectedCategory == null
                      ? const Icon(Icons.category_outlined)
                      : CategoryIcon(
                          icon: AppIconRegistry.resolve(
                            selectedCategory.iconKey,
                          ),
                          colorIndex: ColorPicker.indexOfHex(
                            selectedCategory.colorHex,
                          ),
                          size: CategoryIconSize.small,
                        ),
                  onTap: _pickCategory,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              _PickerRowTile(
                label: 'Ngày giao dịch',
                valueText: DateFormatter.formatDate(_occurredAt),
                leading: const Icon(Icons.calendar_today_outlined),
                onTap: _pickDate,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _noteController,
                label: 'Ghi chú',
                hint: 'Nhập ghi chú ngắn gọn (tối đa 200 ký tự)',
                errorText: _noteError,
                helperText:
                    'Tối đa ${TransactionConstraints.maxNoteLength} ký tự',
                onChanged: (_) {
                  if (_noteError != null) {
                    setState(() => _noteError = null);
                  }
                },
              ),
              if (_type == TransactionType.transfer &&
                  widget.wallets.length < 2) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Cần tối thiểu 2 ví hoạt động khác nhau để lưu giao dịch chuyển khoản.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.warning,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Hủy',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppButton(
                      label: 'Cập nhật nháp',
                      variant: AppButtonVariant.primary,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerRowTile extends StatelessWidget {
  const _PickerRowTile({
    required this.label,
    required this.valueText,
    required this.leading,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final String valueText;
  final Widget leading;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderMedium,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.borderMedium,
              border: Border.all(
                color: errorText != null
                    ? semantic.danger
                    : colorScheme.outlineVariant,
              ),
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        valueText,
                        style: theme.textTheme.bodyLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.danger,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

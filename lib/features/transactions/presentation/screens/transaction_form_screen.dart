import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/camera_service.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../domain/transaction_model.dart';
import '../providers/transaction_providers.dart';
import '../widgets/receipt_image_preview.dart';

/// Màn hình tạo mới hoặc chỉnh sửa giao dịch Chi / Thu / Chuyển khoản (`011`).
class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.initialType = TransactionType.expense,
  });

  final String? transactionId;
  final TransactionType initialType;

  bool get isEditing => transactionId != null;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type;
  int _amount = 0;
  String? _walletId;
  String? _toWalletId;
  String? _categoryId;
  DateTime _occurredAt = DateTime.now();

  String? _amountError;
  String? _walletError;
  String? _toWalletError;
  String? _categoryError;
  String? _noteError;
  String? _submitError;

  bool _initialized = false;
  bool _loadingDefaults = false;
  bool _isSaving = false;
  bool _isPickingImage = false;
  String? _originalAttachmentPath;
  String? _attachmentPath;
  String? _attachmentError;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _applyDefaultsForCreate({
    required TransactionType type,
    required List<WalletWithBalance> activeWallets,
    required List<CategoryModel> activeCategories,
  }) async {
    if (widget.isEditing || _loadingDefaults || activeWallets.isEmpty) return;

    _loadingDefaults = true;
    final lastUsed =
        await ref.read(transactionRepositoryProvider).getLastUsedSelection(type);
    if (!mounted || widget.isEditing) {
      _loadingDefaults = false;
      return;
    }

    final walletIds = activeWallets.map((w) => w.wallet.id).toSet();
    final resolvedWalletId =
        (lastUsed != null && walletIds.contains(lastUsed.walletId))
            ? lastUsed.walletId
            : activeWallets.first.wallet.id;

    String? resolvedToWalletId;
    String? resolvedCategoryId;

    if (type == TransactionType.transfer) {
      final candidate = lastUsed?.secondaryId;
      if (candidate != null &&
          candidate != resolvedWalletId &&
          walletIds.contains(candidate)) {
        resolvedToWalletId = candidate;
      } else {
        resolvedToWalletId = activeWallets
            .map((w) => w.wallet.id)
            .where((id) => id != resolvedWalletId)
            .firstOrNull;
      }
    } else {
      final catType = type == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense;
      final candidates =
          activeCategories.where((c) => c.type == catType).toList();
      final catIds = candidates.map((c) => c.id).toSet();
      if (lastUsed?.secondaryId != null &&
          catIds.contains(lastUsed!.secondaryId)) {
        resolvedCategoryId = lastUsed.secondaryId;
      } else {
        final other = candidates
            .where((c) => c.name.trim().toLowerCase() == 'khác')
            .firstOrNull;
        resolvedCategoryId = other?.id ?? candidates.firstOrNull?.id;
      }
    }

    setState(() {
      _walletId = resolvedWalletId;
      _toWalletId = resolvedToWalletId;
      _categoryId = resolvedCategoryId;
      _loadingDefaults = false;
    });
  }

  void _initFromExisting(TransactionModel tx) {
    if (_initialized) return;
    _initialized = true;
    _type = tx.type;
    _amount = tx.amount;
    final formattedAmount =
        CurrencyFormatter.formatVnd(tx.amount, showSymbol: false);
    _amountController.value = TextEditingValue(
      text: formattedAmount,
      selection: TextSelection.collapsed(offset: formattedAmount.length),
      composing: TextRange.empty,
    );
    _walletId = tx.walletId;
    _toWalletId = tx.toWalletId;
    _categoryId = tx.categoryId;
    _occurredAt = tx.occurredAt.toLocal();
    _noteController.text = tx.note ?? '';
    _originalAttachmentPath = tx.attachmentPath;
    _attachmentPath = tx.attachmentPath;
  }

  Future<void> _pickReceiptImage(ReceiptImageSource source) async {
    if (_isPickingImage || _isSaving) return;
    setState(() {
      _isPickingImage = true;
      _attachmentError = null;
    });

    final camera = ref.read(cameraServiceProvider);
    final pickResult = await camera.pickImage(source: source);
    if (!mounted) return;

    await pickResult.when(
      success: (image) async {
        final saveResult = await camera.saveReceiptImage(image);
        if (!mounted) return;
        saveResult.when(
          success: (savedPath) {
            setState(() {
              _attachmentPath = savedPath;
              _isPickingImage = false;
            });
          },
          failure: (error) {
            setState(() {
              _attachmentError = error.message;
              _isPickingImage = false;
            });
          },
        );
      },
      failure: (error) async {
        setState(() {
          // Người dùng bấm Hủy thì không hiện lỗi đỏ gây nhiễu.
          if (error.message != 'Đã hủy chọn ảnh.') {
            _attachmentError = error.message;
          }
          _isPickingImage = false;
        });
      },
    );
  }

  void _removeReceiptImage() {
    setState(() {
      _attachmentPath = null;
      _attachmentError = null;
    });
  }

  void _onTypeChanged(
    TransactionType newType,
    List<WalletWithBalance> activeWallets,
    List<CategoryModel> activeCategories,
  ) {
    if (widget.isEditing || newType == _type) return;
    setState(() {
      _type = newType;
      _walletError = null;
      _toWalletError = null;
      _categoryError = null;
      _submitError = null;
    });
    _applyDefaultsForCreate(
      type: newType,
      activeWallets: activeWallets,
      activeCategories: activeCategories,
    );
  }

  void _onQuickIncrement(int delta) {
    final next = _amount + delta;
    final clamped = next > TransactionConstraints.maxAmount
        ? TransactionConstraints.maxAmount
        : next;
    final formattedAmount =
        CurrencyFormatter.formatVnd(clamped, showSymbol: false);
    setState(() {
      _amount = clamped;
      _amountController.value = TextEditingValue(
        text: formattedAmount,
        selection: TextSelection.collapsed(offset: formattedAmount.length),
        composing: TextRange.empty,
      );
      _amountError = null;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _occurredAt.isAfter(today) ? today : _occurredAt;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: 'Chọn ngày giao dịch',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );
    if (picked == null || !mounted) return;

    setState(() {
      _occurredAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
      _submitError = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
      helpText: 'Chọn giờ giao dịch',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );
    if (picked == null || !mounted) return;

    setState(() {
      _occurredAt = DateTime(
        _occurredAt.year,
        _occurredAt.month,
        _occurredAt.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _pickWallet({
    required bool isTarget,
    required List<WalletWithBalance> activeWallets,
    required Map<String, WalletWithBalance> allWalletsMap,
  }) async {
    final currentId = isTarget ? _toWalletId : _walletId;
    final optionsMap = <String, WalletWithBalance>{
      for (final w in activeWallets) w.wallet.id: w,
    };
    if (widget.isEditing &&
        currentId != null &&
        !optionsMap.containsKey(currentId) &&
        allWalletsMap.containsKey(currentId)) {
      optionsMap[currentId] = allWalletsMap[currentId]!;
    }

    final options = optionsMap.values
        .map(
          (item) => EntityPickerOption<String>(
            value: item.wallet.id,
            title: item.wallet.name,
            subtitle: item.wallet.type.label,
            badgeText: item.wallet.isArchived ? 'Đã lưu trữ' : null,
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(item.wallet.iconKey),
              colorIndex: ColorPicker.indexOfHex(item.wallet.colorHex),
              size: CategoryIconSize.small,
            ),
            trailingText: CurrencyFormatter.formatVnd(item.currentBalance),
          ),
        )
        .toList();

    final selected = await EntityPickerBottomSheet.showSingle<String>(
      context: context,
      title: isTarget ? 'Chọn ví đích' : (_type == TransactionType.transfer ? 'Chọn ví nguồn' : 'Chọn ví'),
      options: options,
      selectedValue: currentId,
      emptyTitle: 'Chưa có ví',
      emptyDescription: 'Vui lòng tạo ví trước khi ghi nhận giao dịch.',
    );

    if (selected == null || !mounted) return;
    setState(() {
      if (isTarget) {
        _toWalletId = selected;
        _toWalletError = null;
      } else {
        _walletId = selected;
        _walletError = null;
      }
      _submitError = null;
    });
  }

  Future<void> _pickCategory({
    required List<CategoryModel> activeCategories,
    required Map<String, CategoryModel> allCategoriesMap,
  }) async {
    final targetCatType = _type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final optionsMap = <String, CategoryModel>{
      for (final c in activeCategories)
        if (c.type == targetCatType) c.id: c,
    };
    if (widget.isEditing &&
        _categoryId != null &&
        !optionsMap.containsKey(_categoryId) &&
        allCategoriesMap.containsKey(_categoryId)) {
      optionsMap[_categoryId!] = allCategoriesMap[_categoryId!]!;
    }

    final options = optionsMap.values
        .map(
          (cat) => EntityPickerOption<String>(
            value: cat.id,
            title: cat.name,
            badgeText: cat.isArchived ? 'Đã lưu trữ' : null,
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(cat.iconKey),
              colorIndex: ColorPicker.indexOfHex(cat.colorHex),
              size: CategoryIconSize.small,
            ),
          ),
        )
        .toList();

    final selected = await EntityPickerBottomSheet.showSingle<String>(
      context: context,
      title: 'Chọn danh mục',
      options: options,
      selectedValue: _categoryId,
      emptyTitle: 'Chưa có danh mục',
      emptyDescription: 'Vui lòng tạo danh mục trước khi lưu giao dịch.',
    );

    if (selected == null || !mounted) return;
    setState(() {
      _categoryId = selected;
      _categoryError = null;
      _submitError = null;
    });
  }

  bool _validateForm() {
    String? amountErr;
    String? walletErr;
    String? toWalletErr;
    String? categoryErr;
    String? noteErr;

    if (_amount <= 0) {
      amountErr = 'Vui lòng nhập số tiền lớn hơn 0.';
    } else if (_amount > TransactionConstraints.maxAmount) {
      amountErr = 'Số tiền vượt quá 999.999.999.999 ₫.';
    }

    if (_walletId == null || _walletId!.isEmpty) {
      walletErr = _type == TransactionType.transfer
          ? 'Vui lòng chọn ví nguồn.'
          : 'Vui lòng chọn ví.';
    }

    if (_type == TransactionType.transfer) {
      if (_toWalletId == null || _toWalletId!.isEmpty) {
        toWalletErr = 'Vui lòng chọn ví đích.';
      } else if (_toWalletId == _walletId) {
        toWalletErr = 'Ví đích phải khác ví nguồn.';
      }
    } else {
      if (_categoryId == null || _categoryId!.isEmpty) {
        categoryErr = 'Vui lòng chọn danh mục.';
      }
    }

    final noteText = _noteController.text.trim();
    if (noteText.length > TransactionConstraints.maxNoteLength) {
      noteErr = 'Ghi chú tối đa 200 ký tự.';
    }

    setState(() {
      _amountError = amountErr;
      _walletError = walletErr;
      _toWalletError = toWalletErr;
      _categoryError = categoryErr;
      _noteError = noteErr;
      _submitError = null;
    });

    return amountErr == null &&
        walletErr == null &&
        toWalletErr == null &&
        categoryErr == null &&
        noteErr == null;
  }

  Future<void> _submit() async {
    if (_isSaving || !_validateForm()) return;

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    final controller = ref.read(transactionControllerProvider.notifier);
    final note = _noteController.text.trim();

    final result = widget.isEditing
        ? await controller.updateTransaction(
            id: widget.transactionId!,
            amount: _amount,
            walletId: _walletId!,
            toWalletId:
                _type == TransactionType.transfer ? _toWalletId : null,
            categoryId:
                _type == TransactionType.transfer ? null : _categoryId,
            occurredAt: _occurredAt,
            note: note,
            attachmentPath: _attachmentPath,
          )
        : await controller.createTransaction(
            type: _type,
            amount: _amount,
            walletId: _walletId!,
            toWalletId:
                _type == TransactionType.transfer ? _toWalletId : null,
            categoryId:
                _type == TransactionType.transfer ? null : _categoryId,
            occurredAt: _occurredAt,
            note: note,
            attachmentPath: _attachmentPath,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    result.when(
      success: (_) async {
        // Khi thay ảnh mới hoặc gỡ ảnh trên form sửa, dọn file ảnh cũ an toàn.
        if (widget.isEditing &&
            _originalAttachmentPath != null &&
            _originalAttachmentPath != _attachmentPath) {
          try {
            await ref
                .read(cameraServiceProvider)
                .deleteReceiptImage(_originalAttachmentPath);
          } catch (_) {
            // Lỗi dọn file không làm hỏng thao tác lưu giao dịch.
          }
        }
        if (!mounted) return;
        AppSnackbar.show(
          context,
          message:
              widget.isEditing ? 'Đã cập nhật giao dịch.' : 'Đã lưu giao dịch.',
          type: AppSnackbarType.success,
        );
        if (context.canPop()) {
          context.pop(true);
        } else {
          context.go(AppRoutes.transactions);
        }
      },
      failure: (error) {
        setState(() => _submitError = error.message);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final allWalletsMapAsync = ref.watch(allWalletsMapProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final allCategoriesMapAsync = ref.watch(allCategoriesMapProvider);

    final existingTxAsync = widget.isEditing
        ? ref.watch(transactionByIdProvider(widget.transactionId!))
        : null;

    if (widget.isEditing) {
      if (existingTxAsync!.isLoading ||
          allWalletsMapAsync.isLoading ||
          allCategoriesMapAsync.isLoading) {
        return Scaffold(
          appBar: AppBar(title: const Text('Sửa giao dịch')),
          body: const AppLoading(message: 'Đang tải giao dịch...'),
        );
      }
      if (existingTxAsync.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('Sửa giao dịch')),
          body: AppErrorView(
            title: 'Không tải được giao dịch',
            message: existingTxAsync.error.toString(),
            onRetry: () => ref.invalidate(
              transactionByIdProvider(widget.transactionId!),
            ),
          ),
        );
      }
      final existing = existingTxAsync.value;
      if (existing == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Sửa giao dịch')),
          body: AppEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Không tìm thấy giao dịch',
            description: 'Giao dịch có thể đã bị xóa.',
            actionLabel: 'Quay lại',
            onAction: () => context.pop(),
          ),
        );
      }
      _initFromExisting(existing);
    }

    if (walletsAsync.isLoading || categoriesAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Sửa giao dịch' : 'Thêm giao dịch'),
        ),
        body: const AppLoading(message: 'Đang tải ví và danh mục...'),
      );
    }

    if (walletsAsync.hasError || categoriesAsync.hasError) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Sửa giao dịch' : 'Thêm giao dịch'),
        ),
        body: AppErrorView(
          title: 'Không tải được dữ liệu',
          message: 'Đã xảy ra lỗi khi đọc ví hoặc danh mục.',
          onRetry: () {
            ref.invalidate(walletsProvider);
            ref.invalidate(categoriesProvider);
          },
        ),
      );
    }

    final activeWallets = walletsAsync.value ?? const [];
    final allWalletsMap = allWalletsMapAsync.value ?? const {};
    final activeCategories = categoriesAsync.value ?? const [];
    final allCategoriesMap = allCategoriesMapAsync.value ?? const {};

    // T020: Nếu tạo mới nhưng chưa có ví active nào.
    if (!widget.isEditing && activeWallets.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Thêm giao dịch')),
        body: AppEmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Chưa có ví nào',
          description:
              'Bạn cần tạo ít nhất một ví đang hoạt động để ghi nhận giao dịch.',
          actionLabel: 'Tạo ví ngay',
          onAction: () => context.push(AppRoutes.walletNew),
        ),
      );
    }

    if (!widget.isEditing && !_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _applyDefaultsForCreate(
          type: _type,
          activeWallets: activeWallets,
          activeCategories: activeCategories,
        );
      });
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final selectedWallet = _walletId != null ? allWalletsMap[_walletId!] : null;
    final selectedToWallet =
        _toWalletId != null ? allWalletsMap[_toWalletId!] : null;
    final selectedCategory =
        _categoryId != null ? allCategoriesMap[_categoryId!] : null;

    final flowKind = switch (_type) {
      TransactionType.expense => AmountFlowKind.expense,
      TransactionType.income => AmountFlowKind.income,
      TransactionType.transfer => AmountFlowKind.transfer,
    };

    // Cảnh báo âm số dư ví nguồn khi chuyển khoản.
    final transferWillOverdraft = _type == TransactionType.transfer &&
        selectedWallet != null &&
        _amount > 0 &&
        (selectedWallet.currentBalance - _amount) < 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Sửa giao dịch' : 'Thêm giao dịch'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Chọn loại giao dịch (khóa khi sửa).
                SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionType.expense,
                      label: Text('Chi'),
                      icon: Icon(Icons.arrow_upward_rounded),
                    ),
                    ButtonSegment(
                      value: TransactionType.income,
                      label: Text('Thu'),
                      icon: Icon(Icons.arrow_downward_rounded),
                    ),
                    ButtonSegment(
                      value: TransactionType.transfer,
                      label: Text('Chuyển'),
                      icon: Icon(Icons.swap_horiz_rounded),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: widget.isEditing
                      ? null
                      : (selection) => _onTypeChanged(
                            selection.first,
                            activeWallets,
                            activeCategories,
                          ),
                ),
                if (widget.isEditing) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Không thể đổi loại giao dịch khi chỉnh sửa.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                // Ô nhập số tiền chính + gợi ý cộng dồn.
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppAmountField(
                        controller: _amountController,
                        label: 'Số tiền (VND)',
                        errorText: _amountError,
                        variant: AppAmountFieldVariant.hero,
                        flowKind: flowKind,
                        enabled: !_isSaving,
                        onAmountChanged: (value) {
                          setState(() {
                            _amount = value;
                            _amountError = null;
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AmountQuickAddBar(
                        increments: TransactionConstraints.quickAmountIncrements,
                        enabled: !_isSaving,
                        onIncrement: _onQuickIncrement,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Chọn ví (hoặc Ví nguồn / Ví đích cho chuyển khoản).
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PickerFieldTile(
                        label: _type == TransactionType.transfer
                            ? 'Ví nguồn'
                            : 'Ví',
                        valueText: selectedWallet == null
                            ? 'Chọn ví'
                            : selectedWallet.wallet.isArchived
                                ? '${selectedWallet.wallet.name} (Đã lưu trữ)'
                                : selectedWallet.wallet.name,
                        trailingText: selectedWallet == null
                            ? null
                            : CurrencyFormatter.formatVnd(
                                selectedWallet.currentBalance,
                              ),
                        icon: selectedWallet == null
                            ? Icons.account_balance_wallet_outlined
                            : AppIconRegistry.resolve(
                                selectedWallet.wallet.iconKey,
                              ),
                        colorIndex: selectedWallet == null
                            ? 11
                            : ColorPicker.indexOfHex(
                                selectedWallet.wallet.colorHex,
                              ),
                        errorText: _walletError,
                        onTap: _isSaving
                            ? null
                            : () => _pickWallet(
                                  isTarget: false,
                                  activeWallets: activeWallets,
                                  allWalletsMap: allWalletsMap,
                                ),
                      ),
                      if (_type == TransactionType.transfer) ...[
                        const Divider(height: AppSpacing.lg),
                        _PickerFieldTile(
                          label: 'Ví đích',
                          valueText: selectedToWallet == null
                              ? 'Chọn ví đích'
                              : selectedToWallet.wallet.isArchived
                                  ? '${selectedToWallet.wallet.name} (Đã lưu trữ)'
                                  : selectedToWallet.wallet.name,
                          trailingText: selectedToWallet == null
                              ? null
                              : CurrencyFormatter.formatVnd(
                                  selectedToWallet.currentBalance,
                                ),
                          icon: selectedToWallet == null
                              ? Icons.account_balance_wallet_outlined
                              : AppIconRegistry.resolve(
                                  selectedToWallet.wallet.iconKey,
                                ),
                          colorIndex: selectedToWallet == null
                              ? 11
                              : ColorPicker.indexOfHex(
                                  selectedToWallet.wallet.colorHex,
                                ),
                          errorText: _toWalletError,
                          onTap: _isSaving
                              ? null
                              : () => _pickWallet(
                                    isTarget: true,
                                    activeWallets: activeWallets,
                                    allWalletsMap: allWalletsMap,
                                  ),
                        ),
                      ] else ...[
                        const Divider(height: AppSpacing.lg),
                        _PickerFieldTile(
                          label: 'Danh mục',
                          valueText: selectedCategory == null
                              ? 'Chọn danh mục'
                              : selectedCategory.isArchived
                                  ? '${selectedCategory.name} (Đã lưu trữ)'
                                  : selectedCategory.name,
                          icon: selectedCategory == null
                              ? Icons.category_outlined
                              : AppIconRegistry.resolve(
                                  selectedCategory.iconKey,
                                ),
                          colorIndex: selectedCategory == null
                              ? 11
                              : ColorPicker.indexOfHex(
                                  selectedCategory.colorHex,
                                ),
                          errorText: _categoryError,
                          onTap: _isSaving
                              ? null
                              : () => _pickCategory(
                                    activeCategories: activeCategories,
                                    allCategoriesMap: allCategoriesMap,
                                  ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (transferWillOverdraft) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: semantic.danger.withValues(alpha: 0.1),
                      borderRadius: AppRadius.borderMedium,
                      border: Border.all(color: semantic.danger),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: semantic.danger,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Số dư ví nguồn sau chuyển khoản sẽ âm (${CurrencyFormatter.formatVnd(selectedWallet.currentBalance - _amount)}).',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: semantic.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                // Chọn ngày giờ & Ghi chú.
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isSaving ? null : _pickDate,
                              icon: const Icon(Icons.calendar_today_outlined),
                              label: Text(DateFormatter.formatDate(_occurredAt)),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: _isSaving ? null : _pickTime,
                            icon: const Icon(Icons.access_time_outlined),
                            label: Text(DateFormatter.formatTime(_occurredAt)),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _noteController,
                        label: 'Ghi chú (tùy chọn)',
                        hint: 'Ví dụ: Ăn trưa cùng nhóm...',
                        maxLines: 2,
                        errorText: _noteError,
                        enabled: !_isSaving,
                        onChanged: (_) {
                          if (_noteError != null) {
                            setState(() => _noteError = null);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Ảnh hóa đơn / chứng từ đính kèm (tối đa 1 ảnh).
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ảnh hóa đơn (tùy chọn)',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (_attachmentPath != null) ...[
                        ReceiptImagePreview(
                          pathOrDataUri: _attachmentPath!,
                          onRemove: _isSaving ? null : _removeReceiptImage,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Row(
                        children: [
                          if (!kIsWeb) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: (_isSaving || _isPickingImage)
                                    ? null
                                    : () => _pickReceiptImage(
                                          ReceiptImageSource.camera,
                                        ),
                                icon: const Icon(Icons.photo_camera_outlined),
                                label: const Text('Chụp ảnh'),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: (_isSaving || _isPickingImage)
                                  ? null
                                  : () => _pickReceiptImage(
                                        ReceiptImageSource.gallery,
                                      ),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: Text(
                                _isPickingImage
                                    ? 'Đang xử lý...'
                                    : 'Chọn ảnh từ máy',
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_attachmentError != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _attachmentError!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (_submitError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _submitError!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),

                AppButton(
                  label: widget.isEditing ? 'Lưu thay đổi' : 'Lưu giao dịch',
                  isFullWidth: true,
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _submit,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerFieldTile extends StatelessWidget {
  const _PickerFieldTile({
    required this.label,
    required this.valueText,
    required this.icon,
    required this.colorIndex,
    this.trailingText,
    this.errorText,
    this.onTap,
  });

  final String label;
  final String valueText;
  final IconData icon;
  final int colorIndex;
  final String? trailingText;
  final String? errorText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderMedium,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryIcon(
                  icon: icon,
                  colorIndex: colorIndex,
                  size: CategoryIconSize.small,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        valueText,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (trailingText != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    trailingText!,
                    style: AppTypography.tabular(
                      (theme.textTheme.labelLarge ?? const TextStyle())
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            if (errorText != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                errorText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

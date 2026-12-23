import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/wallet_model.dart';
import '../providers/wallet_providers.dart';

/// Màn hình tạo mới hoặc chỉnh sửa ví tiền.
class WalletFormScreen extends ConsumerStatefulWidget {
  const WalletFormScreen({
    super.key,
    this.walletId,
  });

  final String? walletId;

  bool get isEditing => walletId != null;

  @override
  ConsumerState<WalletFormScreen> createState() => _WalletFormScreenState();
}

class _WalletFormScreenState extends ConsumerState<WalletFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();

  WalletType _selectedType = WalletType.cash;
  String _selectedIconKey = WalletType.cash.defaultIconKey;
  String _selectedColorHex = ColorPicker.hexPalette[6];
  String? _balanceError;
  bool _initializedFromExisting = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _populateFromWallet(WalletWithBalance item) {
    if (_initializedFromExisting) return;
    _initializedFromExisting = true;
    final wallet = item.wallet;
    _nameController.text = wallet.name;
    final formattedBalance = wallet.initialBalance == 0
        ? ''
        : CurrencyFormatter.formatInputDigits(wallet.initialBalance.toString());
    _balanceController.value = TextEditingValue(
      text: formattedBalance,
      selection: TextSelection.collapsed(offset: formattedBalance.length),
      composing: TextRange.empty,
    );
    _selectedType = wallet.type;
    _selectedIconKey = wallet.iconKey;
    _selectedColorHex = wallet.colorHex;
  }

  Future<void> _submit({required bool lockType}) async {
    setState(() => _balanceError = null);

    final rawBalance = _balanceController.text.trim();
    if (rawBalance.startsWith('-')) {
      setState(() => _balanceError = 'Số dư ban đầu không được là số âm.');
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedBalance =
        rawBalance.isEmpty ? 0 : CurrencyFormatter.parseVndInput(rawBalance);
    if (parsedBalance < WalletConstraints.minInitialBalance) {
      setState(() => _balanceError = 'Số dư ban đầu không được là số âm.');
      return;
    }
    if (parsedBalance > WalletConstraints.maxInitialBalance) {
      setState(() => _balanceError = 'Số dư ban đầu vượt quá giới hạn cho phép.');
      return;
    }

    setState(() => _isSaving = true);
    final controller = ref.read(walletControllerProvider.notifier);

    final result = widget.isEditing
        ? await controller.updateWallet(
            id: widget.walletId!,
            name: _nameController.text,
            type: _selectedType,
            initialBalance: parsedBalance,
            colorHex: _selectedColorHex,
            iconKey: _selectedIconKey,
          )
        : await controller.createWallet(
            name: _nameController.text,
            type: _selectedType,
            initialBalance: parsedBalance,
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
              ? 'Đã cập nhật thông tin ví.'
              : 'Đã tạo ví mới thành công.',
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
    final title = widget.isEditing ? 'Chỉnh sửa ví' : 'Tạo ví mới';

    if (!widget.isEditing) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _buildFormBody(context, lockType: false),
      );
    }

    final walletAsync = ref.watch(walletByIdProvider(widget.walletId!));
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: walletAsync.when(
        loading: () => const AppLoading(
          variant: AppLoadingVariant.inline,
          message: 'Đang tải thông tin ví...',
        ),
        error: (_, _) => AppErrorView(
          message: 'Không thể tải thông tin ví. Vui lòng thử lại.',
          onRetry: () => ref.invalidate(walletByIdProvider(widget.walletId!)),
        ),
        data: (item) {
          if (item == null) {
            return AppEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Không tìm thấy ví',
              description: 'Ví có thể đã bị xóa hoặc không còn tồn tại.',
              actionLabel: 'Quay lại',
              onAction: () => context.pop(),
            );
          }
          _populateFromWallet(item);
          return _buildFormBody(context, lockType: item.hasTransactions);
        },
      ),
    );
  }

  Widget _buildFormBody(BuildContext context, {required bool lockType}) {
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
                          label: 'Tên ví',
                          hint: 'Ví dụ: Tiền mặt, MB Bank, MoMo',
                          prefixIcon: Icons.label_outline_rounded,
                          enabled: !_isSaving,
                          validator: (value) {
                            final trimmed = (value ?? '').trim();
                            if (trimmed.isEmpty) {
                              return 'Vui lòng nhập tên ví.';
                            }
                            if (trimmed.length > WalletConstraints.maxNameLength) {
                              return 'Tên ví tối đa ${WalletConstraints.maxNameLength} ký tự.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Loại ví',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SegmentedButton<WalletType>(
                          segments: [
                            for (final type in WalletType.values)
                              ButtonSegment<WalletType>(
                                value: type,
                                label: Text(type.label),
                                icon: Icon(
                                  AppIconRegistry.resolve(type.defaultIconKey),
                                  size: 18,
                                ),
                              ),
                          ],
                          selected: {_selectedType},
                          onSelectionChanged: (_isSaving || lockType)
                              ? null
                              : (selection) {
                                  if (selection.isEmpty) return;
                                  setState(() {
                                    _selectedType = selection.first;
                                    if (!widget.isEditing) {
                                      _selectedIconKey =
                                          _selectedType.defaultIconKey;
                                    }
                                  });
                                },
                        ),
                        if (lockType) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Không thể đổi loại ví vì ví đã có giao dịch liên kết.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        AppAmountField(
                          controller: _balanceController,
                          label: 'Số dư ban đầu (để trống = 0 ₫)',
                          hint: '0',
                          errorText: _balanceError,
                          enabled: !_isSaving,
                          onAmountChanged: (_) {
                            if (_balanceError != null) {
                              setState(() => _balanceError = null);
                            }
                          },
                        ),
                        if (widget.isEditing) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Số dư hiện tại được tính tự động từ số dư ban đầu và giao dịch, không sửa tay trực tiếp.',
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
                          icons: AppIconRegistry.walletIcons,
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
                    label: widget.isEditing ? 'Lưu thay đổi' : 'Tạo ví',
                    isFullWidth: true,
                    isLoading: _isSaving,
                    onPressed: () => _submit(lockType: lockType),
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

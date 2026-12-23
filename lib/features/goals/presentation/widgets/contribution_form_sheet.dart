import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../providers/goal_providers.dart';

/// Bottom sheet nạp tiền vào mục tiêu tiết kiệm.
class ContributionFormSheet extends ConsumerStatefulWidget {
  const ContributionFormSheet({super.key, required this.goalId});

  final String goalId;

  static Future<bool?> show(BuildContext context, {required String goalId}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(
        maxWidth: ResponsiveBreakpoints.maxFormWidth,
      ),
      builder: (_) => ContributionFormSheet(goalId: goalId),
    );
  }

  @override
  ConsumerState<ContributionFormSheet> createState() =>
      _ContributionFormSheetState();
}

class _ContributionFormSheetState extends ConsumerState<ContributionFormSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  int _amount = 0;
  String? _walletId;
  DateTime _date = DateTime.now();
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickWallet(List<WalletWithBalance> wallets) async {
    final picked = await EntityPickerBottomSheet.showSingle<WalletWithBalance>(
      context: context,
      title: 'Nguồn tiền (tùy chọn)',
      options: [
        for (final w in wallets)
          EntityPickerOption<WalletWithBalance>(
            value: w,
            title: w.wallet.name,
            subtitle: 'Số dư: ${CurrencyFormatter.formatVnd(w.currentBalance)}',
            leading: CategoryIcon(
              icon: AppIconRegistry.resolve(w.wallet.iconKey),
              colorIndex: ColorPicker.indexOfHex(w.wallet.colorHex),
              size: CategoryIconSize.small,
            ),
          ),
      ],
      selectedValue:
          wallets.where((w) => w.wallet.id == _walletId).firstOrNull,
      emptyTitle: 'Chưa có ví nào',
      emptyDescription: 'Bạn vẫn có thể nạp tiền không gắn ví.',
    );
    if (picked != null && mounted) {
      setState(() => _walletId = picked.wallet.id);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Chọn ngày nạp tiền',
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save(List<WalletWithBalance> wallets) async {
    if (_isSaving) return;
    if (_amount <= 0) {
      setState(() => _errorText = 'Vui lòng nhập số tiền nạp lớn hơn 0.');
      return;
    }

    final selectedWallet = _walletId == null
        ? null
        : wallets.where((w) => w.wallet.id == _walletId).firstOrNull;
    if (selectedWallet != null && _amount > selectedWallet.currentBalance) {
      setState(
        () => _errorText =
            'Số dư ví "${selectedWallet.wallet.name}" không đủ (hiện có ${CurrencyFormatter.formatVnd(selectedWallet.currentBalance)}).',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final result = await ref
        .read(goalControllerProvider.notifier)
        .addContribution(
          goalId: widget.goalId,
          walletId: _walletId,
          amount: _amount,
          contributedAt: _date,
          note: _noteController.text,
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
    final wallets = ref.watch(walletsProvider).value ?? const [];
    final selectedWallet =
        wallets.where((w) => w.wallet.id == _walletId).firstOrNull;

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
          Text('Nạp tiền vào mục tiêu', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          AppAmountField(
            controller: _amountController,
            label: 'Số tiền nạp (VND)',
            variant: AppAmountFieldVariant.hero,
            flowKind: AmountFlowKind.income,
            enabled: !_isSaving,
            errorText: _errorText,
            onAmountChanged: (val) => setState(() {
              _amount = val;
              _errorText = null;
            }),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            variant: AppCardVariant.tinted,
            onTap: _isSaving ? null : () => _pickWallet(wallets),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet_outlined),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    selectedWallet == null
                        ? 'Ví nguồn (tùy chọn)'
                        : '${selectedWallet.wallet.name} (${CurrencyFormatter.formatVnd(selectedWallet.currentBalance)})',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                if (_walletId != null)
                  IconButton(
                    tooltip: 'Bỏ chọn ví',
                    onPressed: () => setState(() => _walletId = null),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            variant: AppCardVariant.tinted,
            onTap: _isSaving ? null : _pickDate,
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 20),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Ngày nạp: ${DateFormatter.formatShortDate(_date)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _noteController,
            label: 'Ghi chú (tùy chọn)',
            enabled: !_isSaving,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Xác nhận nạp tiền',
            isLoading: _isSaving,
            onPressed: () => _save(wallets),
          ),
        ],
      ),
    );
  }
}

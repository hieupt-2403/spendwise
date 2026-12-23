import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/split_bill_model.dart';
import '../providers/split_bill_providers.dart';

/// Bottom sheet tạo hóa đơn chia tiền nhóm (tự chia đều VND chính xác phần dư).
class SplitBillFormSheet extends ConsumerStatefulWidget {
  const SplitBillFormSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(
        maxWidth: ResponsiveBreakpoints.maxFormWidth,
      ),
      builder: (_) => const SplitBillFormSheet(),
    );
  }

  @override
  ConsumerState<SplitBillFormSheet> createState() => _SplitBillFormSheetState();
}

class _SplitBillFormSheetState extends ConsumerState<SplitBillFormSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final List<TextEditingController> _participantControllers = [
    TextEditingController(text: 'Tôi'),
    TextEditingController(),
  ];

  int _totalAmount = 0;
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    for (final c in _participantControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addParticipant() {
    setState(() {
      _participantControllers.add(TextEditingController());
    });
  }

  void _removeParticipant(int index) {
    if (_participantControllers.length <= SplitBillConstraints.minParticipants) {
      return;
    }
    final removed = _participantControllers.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (_totalAmount <= 0) {
      setState(() => _errorText = 'Vui lòng nhập tổng tiền lớn hơn 0.');
      return;
    }

    final shares = splitEquallyVnd(_totalAmount, _participantControllers.length);
    final participants = [
      for (var i = 0; i < _participantControllers.length; i++)
        SplitBillParticipantInput(
          name: _participantControllers[i].text,
          shareAmount: shares[i],
          isPaid: i == 0,
        ),
    ];

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final result = await ref
        .read(splitBillControllerProvider.notifier)
        .createSplitBill(
          title: _titleController.text,
          totalAmount: _totalAmount,
          occurredAt: DateTime.now(),
          note: _noteController.text,
          participants: participants,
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
    final shares = _totalAmount > 0
        ? splitEquallyVnd(_totalAmount, _participantControllers.length)
        : List<int>.filled(_participantControllers.length, 0);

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
          Text('Tạo hóa đơn chia tiền', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _titleController,
            label: 'Tên hóa đơn',
            hint: 'Ví dụ: Ăn lẩu tối thứ 6...',
            enabled: !_isSaving,
          ),
          const SizedBox(height: AppSpacing.md),
          AppAmountField(
            controller: _amountController,
            label: 'Tổng tiền (VND)',
            flowKind: AmountFlowKind.expense,
            enabled: !_isSaving,
            onAmountChanged: (val) => setState(() {
              _totalAmount = val;
              _errorText = null;
            }),
          ),
          const SizedBox(height: AppSpacing.md),
          AppSectionHeader(
            title: 'Thành viên (${_participantControllers.length})',
            actionLabel: 'Thêm người',
            onAction: _isSaving ? null : _addParticipant,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < _participantControllers.length; i++) ...[
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _participantControllers[i],
                    label: 'Người ${i + 1}',
                    helperText: shares[i] > 0
                        ? 'Phần chia: ${CurrencyFormatter.formatVnd(shares[i])}'
                        : null,
                    enabled: !_isSaving,
                  ),
                ),
                if (_participantControllers.length >
                    SplitBillConstraints.minParticipants)
                  IconButton(
                    tooltip: 'Xóa người này',
                    onPressed: _isSaving ? null : () => _removeParticipant(i),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppTextField(
            controller: _noteController,
            label: 'Ghi chú (tùy chọn)',
            enabled: !_isSaving,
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
            label: 'Lưu hóa đơn',
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

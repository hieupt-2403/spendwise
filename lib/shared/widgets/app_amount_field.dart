import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/currency_formatter.dart';

/// Biến thể hiển thị của [AppAmountField].
enum AppAmountFieldVariant {
  compact,
  hero,
}

/// Phân loại dòng tiền để tô màu ngữ nghĩa số tiền.
enum AmountFlowKind {
  neutral,
  income,
  expense,
  transfer,
}

/// Ô nhập số tiền VND tự động định dạng dấu chấm hàng nghìn và bật `tabular figures`.
class AppAmountField extends StatefulWidget {
  const AppAmountField({
    super.key,
    this.controller,
    this.label,
    this.hint = '0',
    this.errorText,
    this.variant = AppAmountFieldVariant.compact,
    this.flowKind = AmountFlowKind.neutral,
    this.enabled = true,
    this.onAmountChanged,
  });

  final TextEditingController? controller;
  final String? label;
  final String hint;
  final String? errorText;
  final AppAmountFieldVariant variant;
  final AmountFlowKind flowKind;
  final bool enabled;
  final ValueChanged<int>? onAmountChanged;

  @override
  State<AppAmountField> createState() => _AppAmountFieldState();
}

class _AppAmountFieldState extends State<AppAmountField> {
  static final _VndCurrencyInputFormatter _currencyFormatter =
      _VndCurrencyInputFormatter();

  late final TextEditingController _internalController;
  bool _ownsController = false;

  TextEditingController get _controller =>
      widget.controller ?? _internalController;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController();
      _ownsController = true;
    }
  }

  @override
  void didUpdateWidget(covariant AppAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller &&
        widget.controller == null &&
        !_ownsController) {
      _internalController = TextEditingController();
      _ownsController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _internalController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final amountColor = switch (widget.flowKind) {
      AmountFlowKind.neutral => colorScheme.onSurface,
      AmountFlowKind.income => semantic.income,
      AmountFlowKind.expense => semantic.expense,
      AmountFlowKind.transfer => semantic.transfer,
    };

    final baseStyle = widget.variant == AppAmountFieldVariant.hero
        ? theme.textTheme.displaySmall
        : theme.textTheme.titleMedium;

    final effectiveStyle = AppTypography.tabular(
      (baseStyle ?? const TextStyle()).copyWith(
        color: widget.enabled
            ? amountColor
            : colorScheme.onSurface.withValues(alpha: 0.38),
      ),
    );

    return TextFormField(
      controller: _controller,
      enabled: widget.enabled,
      keyboardType: TextInputType.number,
      textAlign: widget.variant == AppAmountFieldVariant.hero
          ? TextAlign.center
          : TextAlign.start,
      style: effectiveStyle,
      inputFormatters: [_currencyFormatter],
      onChanged: (value) {
        widget.onAmountChanged?.call(CurrencyFormatter.parseVndInput(value));
      },
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        errorText: widget.errorText,
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        suffixText: '₫',
        suffixStyle: effectiveStyle.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _VndCurrencyInputFormatter extends TextInputFormatter {
  static const int _maxDigits = 12;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawText = newValue.text;
    final digitsOnly = rawText.replaceAll(RegExp(r'[^0-9]'), '');

    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
        composing: TextRange.empty,
      );
    }

    // Chặn vượt quá 12 chữ số (999.999.999.999 ₫) để không bao giờ tràn int
    // hoặc xóa trắng ô nhập.
    if (digitsOnly.length > _maxDigits) {
      final safeOffset = oldValue.selection.end.clamp(0, oldValue.text.length);
      return TextEditingValue(
        text: oldValue.text,
        selection: TextSelection.collapsed(offset: safeOffset),
        composing: TextRange.empty,
      );
    }

    final formatted = CurrencyFormatter.formatInputDigits(digitsOnly);
    if (formatted.isEmpty) {
      final safeOffset = oldValue.selection.end.clamp(0, oldValue.text.length);
      return TextEditingValue(
        text: oldValue.text,
        selection: TextSelection.collapsed(offset: safeOffset),
        composing: TextRange.empty,
      );
    }

    // Tính lại vị trí con trỏ theo số lượng chữ số nằm trước con trỏ mới,
    // đảm bảo luôn nằm trong [0, formatted.length] và xóa composing range.
    final rawCursor = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, rawText.length)
        : rawText.length;
    final digitsBeforeCursor =
        rawText.substring(0, rawCursor).replaceAll(RegExp(r'[^0-9]'), '').length;

    final targetOffset = _offsetForDigitCount(formatted, digitsBeforeCursor)
        .clamp(0, formatted.length);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: targetOffset),
      composing: TextRange.empty,
    );
  }

  /// Trả về index trong [formatted] đứng ngay sau [digitCount] chữ số đầu tiên.
  int _offsetForDigitCount(String formatted, int digitCount) {
    if (digitCount <= 0) return 0;
    var seenDigits = 0;
    for (var i = 0; i < formatted.length; i++) {
      final code = formatted.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        seenDigits++;
        if (seenDigits == digitCount) {
          return i + 1;
        }
      }
    }
    return formatted.length;
  }
}

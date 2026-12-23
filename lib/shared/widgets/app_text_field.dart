import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';

/// Các biến thể của [AppTextField] theo `MASTER.md`.
enum AppTextFieldVariant {
  singleLine,
  multiline,
  search,
}

/// Ô nhập văn bản chuẩn hóa của SpendWise.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.helperText,
    this.variant = AppTextFieldVariant.singleLine,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.maxLines,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.validator,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final String? helperText;
  final AppTextFieldVariant variant;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int? maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final FormFieldValidator<String>? validator;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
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
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onTextChanged);
      if (widget.controller == null && !_ownsController) {
        _internalController = TextEditingController();
        _ownsController = true;
      }
      _controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (_ownsController) {
      _internalController.dispose();
    }
    super.dispose();
  }

  void _onTextChanged() {
    if (widget.variant == AppTextFieldVariant.search && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMultiline = widget.variant == AppTextFieldVariant.multiline;
    final isSearch = widget.variant == AppTextFieldVariant.search;

    final effectivePrefix = widget.prefixIcon ??
        (isSearch ? Icons.search_rounded : null);

    Widget? effectiveSuffix = widget.suffixIcon;
    if (isSearch && _controller.text.isNotEmpty && widget.enabled) {
      effectiveSuffix = IconButton(
        tooltip: 'Xóa nội dung tìm kiếm',
        onPressed: () {
          _controller.clear();
          widget.onChanged?.call('');
        },
        icon: const Icon(Icons.close_rounded, size: 20),
      );
    }

    return TextFormField(
      controller: _controller,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType ??
          (isMultiline ? TextInputType.multiline : TextInputType.text),
      textInputAction: widget.textInputAction ??
          (isSearch ? TextInputAction.search : null),
      minLines: isMultiline ? 3 : 1,
      maxLines: widget.maxLines ?? (isMultiline ? 5 : 1),
      style: theme.textTheme.bodyLarge,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint ?? (isSearch ? 'Tìm kiếm...' : null),
        errorText: widget.errorText,
        helperText: widget.helperText,
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        prefixIcon: effectivePrefix != null
            ? Icon(effectivePrefix, size: 22)
            : null,
        suffixIcon: effectiveSuffix,
      ),
    );
  }
}

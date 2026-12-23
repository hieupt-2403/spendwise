import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../layout/responsive_breakpoints.dart';
import 'app_button.dart';

/// Biến thể của [AppDialog].
enum AppDialogVariant {
  confirm,
  destructive,
  info,
}

/// Hộp thoại chuẩn hóa cho SpendWise (giới hạn 320–480dp, hỗ trợ trạng thái loading).
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.message,
    this.variant = AppDialogVariant.confirm,
    this.confirmLabel = 'Xác nhận',
    this.cancelLabel = 'Hủy',
    this.onConfirm,
    this.onCancel,
    this.isLoading = false,
  });

  final String title;
  final String message;
  final AppDialogVariant variant;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final bool isLoading;

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    AppDialogVariant variant = AppDialogVariant.confirm,
    String confirmLabel = 'Xác nhận',
    String cancelLabel = 'Hủy',
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: title,
        message: message,
        variant: variant,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        onCancel: () => Navigator.of(dialogContext).pop(false),
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final confirmVariant = variant == AppDialogVariant.destructive
        ? AppButtonVariant.danger
        : AppButtonVariant.primary;

    return PopScope(
      canPop: !isLoading,
      child: Dialog(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.borderLarge,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: ResponsiveBreakpoints.dialogMinWidth,
            maxWidth: ResponsiveBreakpoints.dialogMaxWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.md),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (variant != AppDialogVariant.info) ...[
                      AppButton(
                        label: cancelLabel,
                        variant: AppButtonVariant.text,
                        onPressed: isLoading
                            ? null
                            : (onCancel ?? () => Navigator.of(context).pop(false)),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    AppButton(
                      label: variant == AppDialogVariant.info
                          ? 'Đóng'
                          : confirmLabel,
                      variant: confirmVariant,
                      isLoading: isLoading,
                      onPressed: onConfirm ?? () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

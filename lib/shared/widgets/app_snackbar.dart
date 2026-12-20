import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../layout/responsive_breakpoints.dart';

/// Các loại thông báo của [AppSnackbar].
enum AppSnackbarType {
  info,
  success,
  warning,
  error,
}

/// Hiển thị thông báo ngắn không chặn thao tác theo chuẩn `MASTER.md`.
abstract final class AppSnackbar {
  static void show(
    BuildContext context, {
    required String message,
    AppSnackbarType type = AppSnackbarType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = !ResponsiveBreakpoints.isMobile(screenWidth);

    final (icon, accentColor) = switch (type) {
      AppSnackbarType.info => (Icons.info_outline_rounded, colorScheme.primary),
      AppSnackbarType.success => (
          Icons.check_circle_outline_rounded,
          semantic.success,
        ),
      AppSnackbarType.warning => (
          Icons.warning_amber_rounded,
          semantic.warning,
        ),
      AppSnackbarType.error => (Icons.error_outline_rounded, semantic.danger),
    };

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          width: isWide ? ResponsiveBreakpoints.snackbarMaxWidth : null,
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.borderMedium,
            side: BorderSide(color: accentColor.withValues(alpha: 0.45)),
          ),
          content: Row(
            children: [
              Icon(icon, color: accentColor, size: 20),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: accentColor,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }
}

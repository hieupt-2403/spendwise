import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

/// Các biến thể của [AppCard] theo `MASTER.md`.
enum AppCardVariant {
  elevated,
  tinted,
  interactive,
}

/// Thẻ chứa nội dung chuẩn của SpendWise.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.variant = AppCardVariant.elevated,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.isEnabled = true,
    this.isLoading = false,
  });

  final Widget child;
  final AppCardVariant variant;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool isEnabled;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = switch (variant) {
      AppCardVariant.elevated => colorScheme.surface,
      AppCardVariant.tinted => colorScheme.surfaceContainerHighest,
      AppCardVariant.interactive => colorScheme.surface,
    };

    final elevation = switch (variant) {
      AppCardVariant.elevated => isDark
          ? AppSpacing.elevationLevel1Dark
          : AppSpacing.elevationLevel1Light,
      AppCardVariant.tinted => AppSpacing.elevationLevel0,
      AppCardVariant.interactive => isDark
          ? AppSpacing.elevationLevel1Dark
          : AppSpacing.elevationLevel1Light,
    };

    final borderSide = variant == AppCardVariant.tinted
        ? BorderSide.none
        : BorderSide(color: colorScheme.outlineVariant, width: 1);

    final content = AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: isEnabled ? 1.0 : 0.5,
      child: Padding(
        padding: padding,
        child: isLoading
            ? Stack(
                children: [
                  Opacity(opacity: 0.35, child: child),
                  const Positioned.fill(
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    ),
                  ),
                ],
              )
            : child,
      ),
    );

    final canTap = isEnabled && !isLoading && onTap != null;

    return Material(
      color: backgroundColor,
      elevation: elevation,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.borderLarge,
        side: borderSide,
      ),
      clipBehavior: Clip.antiAlias,
      child: canTap
          ? InkWell(
              onTap: onTap,
              borderRadius: AppRadius.borderLarge,
              child: content,
            )
          : content,
    );
  }
}

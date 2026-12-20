import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

/// Biến thể của [AppLoading] theo `MASTER.md`.
enum AppLoadingVariant {
  inline,
  overlay,
  skeleton,
}

/// Thành phần hiển thị trạng thái đang tải (inline, overlay, skeleton).
class AppLoading extends StatelessWidget {
  const AppLoading({
    super.key,
    this.variant = AppLoadingVariant.inline,
    this.message,
    this.child,
    this.isLoading = true,
    this.skeletonCount = 3,
    this.skeletonHeight = 68,
  });

  final AppLoadingVariant variant;
  final String? message;
  final Widget? child;
  final bool isLoading;
  final int skeletonCount;
  final double skeletonHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    switch (variant) {
      case AppLoadingVariant.inline:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                if (message != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    message!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        );

      case AppLoadingVariant.overlay:
        return Stack(
          children: [
            ?child,
            if (isLoading)
              Positioned.fill(
                child: ColoredBox(
                  color: colorScheme.surface.withValues(alpha: 0.72),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(strokeWidth: 3),
                        if (message != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            message!,
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );

      case AppLoadingVariant.skeleton:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < skeletonCount; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              _SkeletonBox(height: skeletonHeight),
            ],
          ],
        );
    }
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.borderMedium,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              borderRadius: AppRadius.borderMedium,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 12,
                  width: 140,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                    borderRadius: AppRadius.borderSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  height: 10,
                  width: 90,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    borderRadius: AppRadius.borderSmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

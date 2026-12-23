import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import 'app_button.dart';

/// Biến thể của [AppEmptyState].
enum AppEmptyStateVariant {
  page,
  inline,
}

/// Hiển thị trạng thái chưa có dữ liệu kèm hướng dẫn và CTA tùy chọn.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.description,
    this.icon = Icons.inbox_rounded,
    this.variant = AppEmptyStateVariant.page,
    this.actionLabel,
    this.onAction,
    this.isActionLoading = false,
  });

  final String title;
  final String? description;
  final IconData icon;
  final AppEmptyStateVariant variant;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isActionLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isPage = variant == AppEmptyStateVariant.page;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(isPage ? AppSpacing.xxl : AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: isPage ? 72 : 56,
                height: isPage ? 72 : 56,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: isPage ? 36 : 28,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (description != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  isLoading: isActionLoading,
                  variant: AppButtonVariant.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

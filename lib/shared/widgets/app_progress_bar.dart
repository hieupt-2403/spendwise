import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/currency_formatter.dart';

/// Biến thể của [AppProgressBar].
enum AppProgressBarVariant {
  standard,
  compact,
}

/// Mức cảnh báo ngân sách tính theo tỷ lệ đã chi.
enum BudgetProgressStatus {
  safe,
  warning,
  exceeded,
}

/// Thanh tiến độ ngân sách đổi màu theo mốc `< 80%`, `80% – < 100%`, `>= 100%`.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.progress,
    this.variant = AppProgressBarVariant.standard,
    this.label,
    this.spentAmount,
    this.limitAmount,
    this.isLoading = false,
  });

  /// Tỷ lệ sử dụng (`0.0` = 0%, `0.8` = 80%, `1.0` = 100%). Có thể > 1.0 khi vượt ngân sách.
  final double progress;
  final AppProgressBarVariant variant;
  final String? label;
  final num? spentAmount;
  final num? limitAmount;
  final bool isLoading;

  static BudgetProgressStatus statusFor(double progress) {
    if (progress >= 1.0) return BudgetProgressStatus.exceeded;
    if (progress >= 0.80) return BudgetProgressStatus.warning;
    return BudgetProgressStatus.safe;
  }

  /// Trả về màu ngữ nghĩa tương ứng với mốc tiến độ ngân sách.
  static Color colorForProgress(BuildContext context, double progress) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);
    return switch (statusFor(progress)) {
      BudgetProgressStatus.safe => colorScheme.primary,
      BudgetProgressStatus.warning => semantic.warning,
      BudgetProgressStatus.exceeded => semantic.danger,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final safeProgress = progress.isNaN || progress.isInfinite
        ? 0.0
        : (progress < 0 ? 0.0 : progress);
    final clampedFill = safeProgress.clamp(0.0, 1.0);
    final status = statusFor(safeProgress);
    final fillColor = colorForProgress(context, safeProgress);
    final percentText = '${(safeProgress * 100).round()}%';

    final barHeight = variant == AppProgressBarVariant.standard ? 8.0 : 6.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (variant == AppProgressBarVariant.standard &&
            (label != null || spentAmount != null || limitAmount != null)) ...[
          Row(
            children: [
              if (label != null)
                Expanded(
                  child: Text(
                    label!,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              Text(
                percentText,
                style: AppTypography.tabular(
                  (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
                    color: fillColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        ClipRRect(
          borderRadius: AppRadius.borderFull,
          child: Container(
            key: const Key('app_progress_bar_track'),
            width: double.infinity,
            height: barHeight,
            color: colorScheme.surfaceContainerHighest,
            child: isLoading
                ? LinearProgressIndicator(
                    minHeight: barHeight,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: clampedFill,
                      child: Container(
                        key: const Key('app_progress_bar_fill'),
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: fillColor,
                          borderRadius: AppRadius.borderFull,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        if (variant == AppProgressBarVariant.standard &&
            spentAmount != null &&
            limitAmount != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Đã chi ${CurrencyFormatter.formatVnd(spentAmount!)}',
                      style: AppTypography.tabular(
                        theme.textTheme.bodySmall ?? const TextStyle(),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      status == BudgetProgressStatus.exceeded
                          ? 'Vượt ${CurrencyFormatter.formatVnd(spentAmount! - limitAmount!)}'
                          : 'Hạn mức ${CurrencyFormatter.formatVnd(limitAmount!)}',
                      style: AppTypography.tabular(
                        (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
                          color: status == BudgetProgressStatus.exceeded
                              ? fillColor
                              : colorScheme.onSurfaceVariant,
                          fontWeight: status == BudgetProgressStatus.exceeded
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

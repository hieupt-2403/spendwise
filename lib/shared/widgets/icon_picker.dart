import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import 'app_icon_registry.dart';
import 'color_picker.dart';

/// Bộ chọn biểu tượng dùng chung cho Ví, Danh mục, Mục tiêu tiết kiệm.
class IconPicker extends StatelessWidget {
  const IconPicker({
    super.key,
    required this.selectedIconKey,
    required this.icons,
    required this.onSelected,
    this.accentColorHex,
    this.enabled = true,
  });

  final String selectedIconKey;
  final List<AppIconOption> icons;
  final ValueChanged<String> onSelected;
  final String? accentColorHex;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accentColor = accentColorHex != null
        ? ColorPicker.resolveDisplayColor(context, accentColorHex!)
        : colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final option in icons)
            Semantics(
              button: true,
              selected: option.key == selectedIconKey,
              label: option.label,
              child: Tooltip(
                message: option.label,
                child: InkWell(
                  onTap: enabled ? () => onSelected(option.key) : null,
                  borderRadius: AppRadius.borderMedium,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: option.key == selectedIconKey
                          ? accentColor
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: AppRadius.borderMedium,
                      border: option.key == selectedIconKey
                          ? Border.all(color: accentColor, width: 2)
                          : Border.all(
                              color: colorScheme.outlineVariant,
                              width: 1,
                            ),
                    ),
                    child: Icon(
                      option.icon,
                      size: 22,
                      color: option.key == selectedIconKey
                          ? (isDark
                              ? colorScheme.onPrimary
                              : colorScheme.surface)
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

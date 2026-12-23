import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

/// Bộ chọn 12 màu chuẩn từ palette `MASTER.md` dùng chung cho Ví, Danh mục, Mục tiêu.
///
/// Luôn lưu mã HEX chuẩn khớp `AppColors.lightChartPalette` vào DB để đồng bộ đa nền tảng.
class ColorPicker extends StatelessWidget {
  const ColorPicker({
    super.key,
    required this.selectedColorHex,
    required this.onSelected,
    this.enabled = true,
  });

  final String selectedColorHex;
  final ValueChanged<String> onSelected;
  final bool enabled;

  /// Danh sách 12 mã HEX chuẩn khớp `AppColors.lightChartPalette`.
  static const List<String> hexPalette = [
    '#C2410C', // cat01
    '#0369A1', // cat02
    '#DB2777', // cat03
    '#4F46E5', // cat04
    '#7C3AED', // cat05
    '#DC2626', // cat06
    '#0F766E', // cat07
    '#15803D', // cat08
    '#A16207', // cat09
    '#2563EB', // cat10
    '#0E7490', // cat11
    '#475569', // cat12
  ];

  /// Tìm chỉ số màu (`0..11`) từ mã HEX; trả về `11` (Slate) nếu không khớp.
  static int indexOfHex(String hex) {
    final normalized = hex.trim().toUpperCase();
    for (var i = 0; i < hexPalette.length; i++) {
      if (hexPalette[i] == normalized) return i;
    }
    return hexPalette.length - 1;
  }

  /// Trả về `Color` hiển thị thích ứng Light/Dark theo mã HEX đã lưu.
  static Color resolveDisplayColor(BuildContext context, String hex) {
    final semantic = AppSemanticColors.of(context);
    return semantic.categoryColorAt(indexOfHex(hex));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);
    final selectedNormalized = selectedColorHex.trim().toUpperCase();

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (var i = 0; i < hexPalette.length; i++)
            _ColorOptionTile(
              colorHex: hexPalette[i],
              displayColor: semantic.categoryColorAt(i),
              isSelected: hexPalette[i] == selectedNormalized,
              borderColor: colorScheme.onSurface,
              checkColor: Theme.of(context).brightness == Brightness.dark
                  ? colorScheme.onPrimary
                  : colorScheme.surface,
              onTap: enabled ? () => onSelected(hexPalette[i]) : null,
            ),
        ],
      ),
    );
  }
}

class _ColorOptionTile extends StatelessWidget {
  const _ColorOptionTile({
    required this.colorHex,
    required this.displayColor,
    required this.isSelected,
    required this.borderColor,
    required this.checkColor,
    required this.onTap,
  });

  final String colorHex;
  final Color displayColor;
  final bool isSelected;
  final Color borderColor;
  final Color checkColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Màu $colorHex',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderFull,
        child: SizedBox(
          width: AppSpacing.minTouchTarget,
          height: AppSpacing.minTouchTarget,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: displayColor,
                shape: BoxShape.circle,
                border: isSelected
                    ? Border.all(color: borderColor, width: 2.5)
                    : null,
              ),
              child: isSelected
                  ? Icon(Icons.check_rounded, size: 18, color: checkColor)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

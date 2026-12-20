import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';

/// Kích thước chuẩn của [CategoryIcon] theo `MASTER.md`.
enum CategoryIconSize {
  small(boxSize: 32, iconSize: 18, borderRadius: AppRadius.borderSmall),
  medium(boxSize: 42, iconSize: 22, borderRadius: AppRadius.borderMedium),
  large(boxSize: 52, iconSize: 26, borderRadius: AppRadius.borderLarge);

  const CategoryIconSize({
    required this.boxSize,
    required this.iconSize,
    required this.borderRadius,
  });

  final double boxSize;
  final double iconSize;
  final BorderRadius borderRadius;
}

/// 10 danh mục mặc định quy ước trong mục 7.2 của `MASTER.md`.
enum DefaultCategory {
  food('Ăn uống', Icons.restaurant_rounded, 0),
  transport('Di chuyển', Icons.directions_car_rounded, 1),
  shopping('Mua sắm', Icons.shopping_bag_rounded, 2),
  bills('Hóa đơn', Icons.receipt_long_rounded, 3),
  entertainment('Giải trí', Icons.sports_esports_rounded, 4),
  health('Sức khỏe', Icons.medical_services_rounded, 5),
  education('Giáo dục', Icons.school_rounded, 6),
  salary('Lương', Icons.payments_rounded, 7),
  bonus('Thưởng', Icons.redeem_rounded, 8),
  other('Khác', Icons.category_rounded, 11);

  const DefaultCategory(this.label, this.icon, this.paletteIndex);

  final String label;
  final IconData icon;
  final int paletteIndex;
}

/// Biểu tượng danh mục thu/chi có nền tint tự thích ứng Light/Dark mode.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    super.key,
    required this.icon,
    this.colorIndex = 0,
    this.size = CategoryIconSize.medium,
    this.isSelected = false,
    this.isEnabled = true,
  });

  factory CategoryIcon.fromDefault(
    DefaultCategory category, {
    Key? key,
    CategoryIconSize size = CategoryIconSize.medium,
    bool isSelected = false,
    bool isEnabled = true,
  }) {
    return CategoryIcon(
      key: key,
      icon: category.icon,
      colorIndex: category.paletteIndex,
      size: size,
      isSelected: isSelected,
      isEnabled: isEnabled,
    );
  }

  final IconData icon;
  final int colorIndex;
  final CategoryIconSize size;
  final bool isSelected;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final categoryColor = semantic.categoryColorAt(colorIndex);
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = isSelected
        ? categoryColor
        : categoryColor.withValues(alpha: semantic.categoryTintAlpha);

    final iconColor = isSelected
        ? (isDark ? theme.colorScheme.onPrimary : theme.colorScheme.surface)
        : categoryColor;

    return Opacity(
      opacity: isEnabled ? 1.0 : 0.45,
      child: Container(
        width: size.boxSize,
        height: size.boxSize,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: size.borderRadius,
          border: isSelected
              ? Border.all(color: categoryColor, width: 2)
              : null,
        ),
        child: Icon(
          icon,
          size: size.iconSize,
          color: iconColor,
        ),
      ),
    );
  }
}

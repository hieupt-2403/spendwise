import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../layout/responsive_breakpoints.dart';

/// Mục điều hướng cấp cao nhất dùng cho [AppBottomNav].
class AppNavDestination {
  const AppNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.hasBadge = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool hasBadge;
}

/// Điều hướng thích ứng theo breakpoint: `NavigationBar` (< 600dp) và `NavigationRail` (>= 600dp).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onDestinationSelected,
    this.forceRail = false,
    this.extendedRail = false,
    this.leading,
  });

  final int currentIndex;
  final List<AppNavDestination> destinations;
  final ValueChanged<int> onDestinationSelected;
  final bool forceRail;
  final bool extendedRail;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = forceRail || !ResponsiveBreakpoints.isMobile(width);

    if (useRail) {
      final isExtended = extendedRail || ResponsiveBreakpoints.isDesktop(width);
      return NavigationRail(
        selectedIndex: currentIndex,
        onDestinationSelected: onDestinationSelected,
        extended: isExtended,
        minWidth: 72,
        minExtendedWidth: 220,
        leading: leading != null
            ? Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.sm,
                  bottom: AppSpacing.lg,
                ),
                child: leading,
              )
            : null,
        destinations: [
          for (final item in destinations)
            NavigationRailDestination(
              icon: _NavIcon(icon: item.icon, hasBadge: item.hasBadge),
              selectedIcon: _NavIcon(
                icon: item.selectedIcon,
                hasBadge: item.hasBadge,
              ),
              label: Text(item.label),
            ),
        ],
      );
    }

    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: [
        for (final item in destinations)
          NavigationDestination(
            icon: _NavIcon(icon: item.icon, hasBadge: item.hasBadge),
            selectedIcon: _NavIcon(
              icon: item.selectedIcon,
              hasBadge: item.hasBadge,
            ),
            label: item.label,
          ),
      ],
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.hasBadge,
  });

  final IconData icon;
  final bool hasBadge;

  @override
  Widget build(BuildContext context) {
    final widget = Icon(icon, size: 24);
    if (!hasBadge) return widget;
    return Badge(child: widget);
  }
}

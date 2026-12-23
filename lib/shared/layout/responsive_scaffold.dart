import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../widgets/app_bottom_nav.dart';
import 'responsive_breakpoints.dart';

/// Khung bố cục responsive cho toàn app:
/// - `< 600dp`: dùng `BottomNavigation` ([AppBottomNav])
/// - `>= 600dp`: dùng `NavigationRail`
/// - Giới hạn `maxWidth` nội dung trên Web theo `MASTER.md`.
class ResponsiveScaffold extends StatelessWidget {
  const ResponsiveScaffold({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onDestinationSelected,
    required this.body,
    this.title,
    this.actions,
    this.floatingActionButton,
    this.railLeading,
    this.maxContentWidth = ResponsiveBreakpoints.maxContentWidth,
  });

  final int currentIndex;
  final List<AppNavDestination> destinations;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? railLeading;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = ResponsiveBreakpoints.isMobile(width);

    final centeredBody = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: body,
      ),
    );

    if (isMobile) {
      return Scaffold(
        appBar: title != null
            ? AppBar(
                title: Text(title!),
                actions: actions,
              )
            : null,
        body: SafeArea(child: centeredBody),
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: AppBottomNav(
          currentIndex: currentIndex,
          destinations: destinations,
          onDestinationSelected: onDestinationSelected,
        ),
      );
    }

    return Scaffold(
      appBar: title != null
          ? AppBar(
              title: Text(title!),
              actions: actions,
            )
          : null,
      body: SafeArea(
        child: Row(
          children: [
            AppBottomNav(
              currentIndex: currentIndex,
              destinations: destinations,
              onDestinationSelected: onDestinationSelected,
              forceRail: true,
              leading: railLeading,
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: ResponsiveBreakpoints.horizontalPadding(width),
                  vertical: AppSpacing.lg,
                ),
                child: centeredBody,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}

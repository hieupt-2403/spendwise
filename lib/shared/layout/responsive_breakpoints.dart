import '../../core/theme/app_spacing.dart';

/// Phân loại kích thước màn hình theo `MASTER.md`.
enum ScreenSizeClass {
  mobile,
  tablet,
  desktop,
}

/// Breakpoints và giới hạn layout responsive cho Android + Web.
abstract final class ResponsiveBreakpoints {
  /// Mobile: `< 600dp`, Tablet: `600dp – 1024dp`, Desktop: `> 1024dp`.
  static const double mobileMax = 600.0;
  static const double tabletMax = 1024.0;

  /// Giới hạn bề rộng nội dung trên Web theo `MASTER.md`.
  static const double maxContentWidth = 1120.0;
  static const double maxFormWidth = 640.0;
  static const double snackbarMaxWidth = 420.0;
  static const double dialogMinWidth = 320.0;
  static const double dialogMaxWidth = 480.0;

  static ScreenSizeClass ofWidth(double width) {
    if (width < mobileMax) return ScreenSizeClass.mobile;
    if (width <= tabletMax) return ScreenSizeClass.tablet;
    return ScreenSizeClass.desktop;
  }

  static bool isMobile(double width) => width < mobileMax;

  static bool isTablet(double width) =>
      width >= mobileMax && width <= tabletMax;

  static bool isDesktop(double width) => width > tabletMax;

  static double horizontalPadding(double width) {
    return switch (ofWidth(width)) {
      ScreenSizeClass.mobile => AppSpacing.lg,
      ScreenSizeClass.tablet => AppSpacing.xl,
      ScreenSizeClass.desktop => AppSpacing.xxl,
    };
  }
}

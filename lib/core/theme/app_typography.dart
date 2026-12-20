import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Thang kiểu chữ chuẩn của SpendWise theo `MASTER.md` (font Be Vietnam Pro).
abstract final class AppTypography {
  static const List<String> _fallbackFonts = ['Roboto', 'sans-serif'];

  static TextStyle _base({
    required double fontSize,
    required FontWeight fontWeight,
    required double lineHeight,
    required double letterSpacing,
    required Color color,
  }) {
    return GoogleFonts.beVietnamPro(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing,
      color: color,
    ).copyWith(fontFamilyFallback: _fallbackFonts);
  }

  /// Tạo `TextTheme` đầy đủ 15 vai trò Material 3 với màu chữ mặc định.
  static TextTheme buildTextTheme({
    required Color primaryTextColor,
    required Color secondaryTextColor,
  }) {
    return TextTheme(
      displayLarge: _base(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        lineHeight: 48,
        letterSpacing: -0.5,
        color: primaryTextColor,
      ),
      displayMedium: _base(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        lineHeight: 40,
        letterSpacing: -0.25,
        color: primaryTextColor,
      ),
      displaySmall: _base(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        lineHeight: 36,
        letterSpacing: 0,
        color: primaryTextColor,
      ),
      headlineLarge: _base(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        lineHeight: 32,
        letterSpacing: 0,
        color: primaryTextColor,
      ),
      headlineMedium: _base(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        lineHeight: 28,
        letterSpacing: 0,
        color: primaryTextColor,
      ),
      headlineSmall: _base(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        lineHeight: 28,
        letterSpacing: 0,
        color: primaryTextColor,
      ),
      titleLarge: _base(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        lineHeight: 26,
        letterSpacing: 0,
        color: primaryTextColor,
      ),
      titleMedium: _base(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        lineHeight: 24,
        letterSpacing: 0.15,
        color: primaryTextColor,
      ),
      titleSmall: _base(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        lineHeight: 20,
        letterSpacing: 0.1,
        color: primaryTextColor,
      ),
      bodyLarge: _base(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        lineHeight: 24,
        letterSpacing: 0.15,
        color: primaryTextColor,
      ),
      bodyMedium: _base(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        lineHeight: 20,
        letterSpacing: 0.25,
        color: primaryTextColor,
      ),
      bodySmall: _base(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        lineHeight: 16,
        letterSpacing: 0.4,
        color: secondaryTextColor,
      ),
      labelLarge: _base(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        lineHeight: 20,
        letterSpacing: 0.1,
        color: primaryTextColor,
      ),
      labelMedium: _base(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        lineHeight: 16,
        letterSpacing: 0.5,
        color: secondaryTextColor,
      ),
      labelSmall: _base(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        lineHeight: 16,
        letterSpacing: 0.5,
        color: secondaryTextColor,
      ),
    );
  }

  /// Bật `tabular figures` (`tnum`) để căn thẳng hàng chữ số tiền tệ & tỷ lệ.
  static TextStyle tabular(TextStyle style) {
    return style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

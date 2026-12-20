import 'package:material_ui/material_ui.dart';

/// Bảng token màu chuẩn theo `design-system/spendwise/MASTER.md`.
abstract final class AppColors {
  // Light mode — Core & Surface
  static const Color lightPrimary = Color(0xFF0F766E);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightSecondary = Color(0xFF1D4ED8);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEEF2F6);
  static const Color lightOutline = Color(0xFF64748B);
  static const Color lightOutlineVariant = Color(0xFFCBD5E1);
  static const Color lightOnSurface = Color(0xFF0F172A);
  static const Color lightOnSurfaceVariant = Color(0xFF475569);

  // Dark mode — Core & Surface
  static const Color darkPrimary = Color(0xFF2DD4BF);
  static const Color darkOnPrimary = Color(0xFF042F2E);
  static const Color darkSecondary = Color(0xFF60A5FA);
  static const Color darkOnSecondary = Color(0xFF0B1F3A);
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceVariant = Color(0xFF1E293B);
  static const Color darkOutline = Color(0xFF64748B);
  static const Color darkOutlineVariant = Color(0xFF334155);
  static const Color darkOnSurface = Color(0xFFF8FAFC);
  static const Color darkOnSurfaceVariant = Color(0xFF94A3B8);

  // Semantic — Light
  static const Color lightIncome = Color(0xFF15803D);
  static const Color lightExpense = Color(0xFFDC2626);
  static const Color lightTransfer = Color(0xFF1D4ED8);
  static const Color lightWarning = Color(0xFFB45309);
  static const Color lightDanger = Color(0xFFB91C1C);
  static const Color lightOnDanger = Color(0xFFFFFFFF);
  static const Color lightSuccess = Color(0xFF15803D);

  // Semantic — Dark
  static const Color darkIncome = Color(0xFF4ADE80);
  static const Color darkExpense = Color(0xFFF87171);
  static const Color darkTransfer = Color(0xFF60A5FA);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkDanger = Color(0xFFF87171);
  static const Color darkOnDanger = Color(0xFF450A0A);
  static const Color darkSuccess = Color(0xFF34D399);

  // Chart & Category Palette (12 màu) — Light
  static const List<Color> lightChartPalette = [
    Color(0xFFC2410C), // cat01: Ăn uống
    Color(0xFF0369A1), // cat02: Di chuyển
    Color(0xFFDB2777), // cat03: Mua sắm
    Color(0xFF4F46E5), // cat04: Hóa đơn
    Color(0xFF7C3AED), // cat05: Giải trí
    Color(0xFFDC2626), // cat06: Sức khỏe
    Color(0xFF0F766E), // cat07: Giáo dục
    Color(0xFF15803D), // cat08: Lương
    Color(0xFFA16207), // cat09: Thưởng
    Color(0xFF2563EB), // cat10: Đầu tư / Tiết kiệm
    Color(0xFF0E7490), // cat11: Gia đình / Quà tặng
    Color(0xFF475569), // cat12: Khác
  ];

  // Chart & Category Palette (12 màu) — Dark
  static const List<Color> darkChartPalette = [
    Color(0xFFFB923C), // cat01: Ăn uống
    Color(0xFF38BDF8), // cat02: Di chuyển
    Color(0xFFF472B6), // cat03: Mua sắm
    Color(0xFF818CF8), // cat04: Hóa đơn
    Color(0xFFA78BFA), // cat05: Giải trí
    Color(0xFFF87171), // cat06: Sức khỏe
    Color(0xFF2DD4BF), // cat07: Giáo dục
    Color(0xFF4ADE80), // cat08: Lương
    Color(0xFFFACC15), // cat09: Thưởng
    Color(0xFF60A5FA), // cat10: Đầu tư / Tiết kiệm
    Color(0xFF22D3EE), // cat11: Gia đình / Quà tặng
    Color(0xFF94A3B8), // cat12: Khác
  ];
}

/// ThemeExtension chứa màu ngữ nghĩa tài chính và palette biểu đồ.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.income,
    required this.expense,
    required this.transfer,
    required this.warning,
    required this.danger,
    required this.onDanger,
    required this.success,
    required this.chartPalette,
    required this.categoryTintAlpha,
  });

  final Color income;
  final Color expense;
  final Color transfer;
  final Color warning;
  final Color danger;
  final Color onDanger;
  final Color success;
  final List<Color> chartPalette;
  final double categoryTintAlpha;

  static const AppSemanticColors light = AppSemanticColors(
    income: AppColors.lightIncome,
    expense: AppColors.lightExpense,
    transfer: AppColors.lightTransfer,
    warning: AppColors.lightWarning,
    danger: AppColors.lightDanger,
    onDanger: AppColors.lightOnDanger,
    success: AppColors.lightSuccess,
    chartPalette: AppColors.lightChartPalette,
    categoryTintAlpha: 0.12,
  );

  static const AppSemanticColors dark = AppSemanticColors(
    income: AppColors.darkIncome,
    expense: AppColors.darkExpense,
    transfer: AppColors.darkTransfer,
    warning: AppColors.darkWarning,
    danger: AppColors.darkDanger,
    onDanger: AppColors.darkOnDanger,
    success: AppColors.darkSuccess,
    chartPalette: AppColors.darkChartPalette,
    categoryTintAlpha: 0.18,
  );

  /// Lấy `AppSemanticColors` từ `Theme.of(context)` kèm fallback an toàn theo brightness.
  static AppSemanticColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppSemanticColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  /// Lấy màu danh mục theo chỉ số (0..11), tự động xoay vòng nếu vượt quá 12.
  Color categoryColorAt(int index) {
    final safeIndex = index % chartPalette.length;
    return chartPalette[safeIndex < 0 ? safeIndex + chartPalette.length : safeIndex];
  }

  @override
  AppSemanticColors copyWith({
    Color? income,
    Color? expense,
    Color? transfer,
    Color? warning,
    Color? danger,
    Color? onDanger,
    Color? success,
    List<Color>? chartPalette,
    double? categoryTintAlpha,
  }) {
    return AppSemanticColors(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      transfer: transfer ?? this.transfer,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      success: success ?? this.success,
      chartPalette: chartPalette ?? this.chartPalette,
      categoryTintAlpha: categoryTintAlpha ?? this.categoryTintAlpha,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    final lerpedPalette = List<Color>.generate(
      chartPalette.length,
      (i) => Color.lerp(chartPalette[i], other.chartPalette[i], t) ?? chartPalette[i],
    );
    return AppSemanticColors(
      income: Color.lerp(income, other.income, t) ?? income,
      expense: Color.lerp(expense, other.expense, t) ?? expense,
      transfer: Color.lerp(transfer, other.transfer, t) ?? transfer,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      onDanger: Color.lerp(onDanger, other.onDanger, t) ?? onDanger,
      success: Color.lerp(success, other.success, t) ?? success,
      chartPalette: lerpedPalette,
      categoryTintAlpha:
          t < 0.5 ? categoryTintAlpha : other.categoryTintAlpha,
    );
  }
}

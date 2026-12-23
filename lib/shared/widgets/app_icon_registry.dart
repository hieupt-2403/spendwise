import 'package:material_ui/material_ui.dart';

/// Một tùy chọn biểu tượng an toàn cho tree-shaking Web.
class AppIconOption {
  const AppIconOption({
    required this.key,
    required this.icon,
    required this.label,
  });

  final String key;
  final IconData icon;
  final String label;
}

/// Bảng ánh xạ khóa icon chuỗi (lưu DB) sang `IconData` Material Rounded.
abstract final class AppIconRegistry {
  static const List<AppIconOption> walletIcons = [
    AppIconOption(key: 'payments', icon: Icons.payments_rounded, label: 'Tiền mặt'),
    AppIconOption(
      key: 'account_balance',
      icon: Icons.account_balance_rounded,
      label: 'Ngân hàng',
    ),
    AppIconOption(
      key: 'account_balance_wallet',
      icon: Icons.account_balance_wallet_rounded,
      label: 'Ví điện tử',
    ),
    AppIconOption(
      key: 'credit_card',
      icon: Icons.credit_card_rounded,
      label: 'Thẻ',
    ),
    AppIconOption(
      key: 'savings',
      icon: Icons.savings_rounded,
      label: 'Tiết kiệm',
    ),
    AppIconOption(
      key: 'qr_code_2',
      icon: Icons.qr_code_2_rounded,
      label: 'QR / Ví số',
    ),
    AppIconOption(
      key: 'currency_exchange',
      icon: Icons.currency_exchange_rounded,
      label: 'Giao dịch',
    ),
    AppIconOption(
      key: 'storefront',
      icon: Icons.storefront_rounded,
      label: 'Kinh doanh',
    ),
  ];

  static const List<AppIconOption> categoryIcons = [
    AppIconOption(key: 'restaurant', icon: Icons.restaurant_rounded, label: 'Ăn uống'),
    AppIconOption(
      key: 'directions_car',
      icon: Icons.directions_car_rounded,
      label: 'Di chuyển',
    ),
    AppIconOption(
      key: 'shopping_bag',
      icon: Icons.shopping_bag_rounded,
      label: 'Mua sắm',
    ),
    AppIconOption(
      key: 'receipt_long',
      icon: Icons.receipt_long_rounded,
      label: 'Hóa đơn',
    ),
    AppIconOption(
      key: 'sports_esports',
      icon: Icons.sports_esports_rounded,
      label: 'Giải trí',
    ),
    AppIconOption(
      key: 'medical_services',
      icon: Icons.medical_services_rounded,
      label: 'Sức khỏe',
    ),
    AppIconOption(key: 'school', icon: Icons.school_rounded, label: 'Giáo dục'),
    AppIconOption(key: 'payments', icon: Icons.payments_rounded, label: 'Lương'),
    AppIconOption(key: 'redeem', icon: Icons.redeem_rounded, label: 'Thưởng'),
    AppIconOption(key: 'category', icon: Icons.category_rounded, label: 'Khác'),
    AppIconOption(key: 'local_cafe', icon: Icons.local_cafe_rounded, label: 'Cà phê'),
    AppIconOption(key: 'home', icon: Icons.home_rounded, label: 'Nhà cửa'),
    AppIconOption(key: 'flight', icon: Icons.flight_rounded, label: 'Du lịch'),
    AppIconOption(
      key: 'fitness_center',
      icon: Icons.fitness_center_rounded,
      label: 'Thể thao',
    ),
    AppIconOption(key: 'pets', icon: Icons.pets_rounded, label: 'Thú cưng'),
    AppIconOption(
      key: 'trending_up',
      icon: Icons.trending_up_rounded,
      label: 'Đầu tư',
    ),
    AppIconOption(
      key: 'volunteer_activism',
      icon: Icons.volunteer_activism_rounded,
      label: 'Quà tặng',
    ),
    AppIconOption(key: 'work', icon: Icons.work_rounded, label: 'Công việc'),
  ];

  static final Map<String, IconData> _byKey = {
    for (final item in walletIcons) item.key: item.icon,
    for (final item in categoryIcons) item.key: item.icon,
  };

  /// Trả về `IconData` tương ứng với khóa lưu trong DB (fallback `Icons.category_rounded`).
  static IconData resolve(String iconKey) {
    return _byKey[iconKey] ?? Icons.category_rounded;
  }
}

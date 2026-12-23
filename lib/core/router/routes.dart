/// Khai báo tập trung các đường dẫn route trong SpendWise.
abstract final class AppRoutes {
  static const String overview = '/';
  static const String transactions = '/transactions';
  static const String statistics = '/statistics';
  static const String budgets = '/budgets';
  static const String settings = '/settings';
  static const String devGallery = '/dev/gallery';

  // Quản lý Đa ví & Danh mục (010-wallets-categories)
  static const String wallets = '/wallets';
  static const String walletNew = '/wallets/new';
  static const String walletEdit = '/wallets/:id/edit';

  static const String categories = '/categories';
  static const String categoryNew = '/categories/new';
  static const String categoryEdit = '/categories/:id/edit';

  static String walletEditPath(String id) => '/wallets/$id/edit';

  static String categoryNewPath(String type) => '/categories/new?type=$type';

  static String categoryEditPath(String id) => '/categories/$id/edit';

  // Quản lý Giao dịch Thu/Chi/Chuyển khoản (011-transactions-search-filter)
  static const String transactionNew = '/transactions/new';
  static const String transactionDetail = '/transactions/:id';
  static const String transactionEdit = '/transactions/:id/edit';

  static String transactionNewPath([String? type]) =>
      type == null || type.isEmpty
          ? '/transactions/new'
          : '/transactions/new?type=$type';

  static String transactionDetailPath(String id) => '/transactions/$id';

  static String transactionEditPath(String id) => '/transactions/$id/edit';

  // Ngân sách & Mục tiêu tiết kiệm (021-budgets-saving-goals)
  static const String goalDetail = '/goals/:id';

  static String goalDetailPath(String id) => '/goals/$id';

  // Chia tiền nhóm & Xuất CSV (022-splitbill-export-settings)
  static const String splitBills = '/split-bills';
  static const String splitBillDetail = '/split-bills/:id';
  static const String exportData = '/export';

  static String splitBillDetailPath(String id) => '/split-bills/$id';
}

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

  // Trợ lý AI NLP & Chatbot (003-ai-nlp-assistant)
  static const String aiAssistant = '/ai-assistant';

  static String aiAssistantPath({String? tab}) {
    if (tab == null || tab.trim().isEmpty) {
      return aiAssistant;
    }
    return Uri(
      path: aiAssistant,
      queryParameters: {'tab': tab.trim()},
    ).toString();
  }

  // Xác thực & Đồng bộ đám mây (001-auth-cloud-sync)
  static const String splash = '/splash';
  static const String auth = '/auth';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyEmail = '/auth/verify-email';
  static const String resetPassword = '/auth/reset-password';

  static String authPath({String mode = 'login', String? email}) {
    final params = <String, String>{'mode': mode};
    if (email != null && email.trim().isNotEmpty) {
      params['email'] = email.trim();
    }
    return Uri(path: auth, queryParameters: params).toString();
  }

  static String forgotPasswordPath({String? email, String? error}) {
    final params = <String, String>{};
    if (email != null && email.trim().isNotEmpty) {
      params['email'] = email.trim();
    }
    if (error != null && error.trim().isNotEmpty) {
      params['error'] = error.trim();
    }
    return params.isEmpty
        ? forgotPassword
        : Uri(path: forgotPassword, queryParameters: params).toString();
  }

  static String verifyEmailPath({required String email, String? error}) {
    final params = <String, String>{'email': email.trim()};
    if (error != null && error.trim().isNotEmpty) {
      params['error'] = error.trim();
    }
    return Uri(path: verifyEmail, queryParameters: params).toString();
  }

  static String resetPasswordPath({String? error}) {
    if (error == null || error.trim().isEmpty) {
      return resetPassword;
    }
    return Uri(path: resetPassword, queryParameters: {'error': error.trim()})
        .toString();
  }
}

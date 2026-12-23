import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import '../../features/analytics/presentation/screens/analytics_screen.dart';
import '../../features/auth/data/auth_error_mapper.dart';
import '../../features/auth/domain/auth_models.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/verify_email_screen.dart';
import '../../features/budgets/presentation/screens/budgets_hub_screen.dart';
import '../../features/categories/domain/category_model.dart';
import '../../features/categories/presentation/screens/categories_screen.dart';
import '../../features/categories/presentation/screens/category_form_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/dev_gallery/presentation/screens/widget_gallery_screen.dart';
import '../../features/export/presentation/screens/export_data_screen.dart';
import '../../features/goals/presentation/screens/goal_detail_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/split_bills/presentation/screens/split_bill_detail_screen.dart';
import '../../features/split_bills/presentation/screens/split_bills_screen.dart';
import '../../features/transactions/domain/transaction_model.dart';
import '../../features/transactions/presentation/screens/transaction_detail_screen.dart';
import '../../features/transactions/presentation/screens/transaction_form_screen.dart';
import '../../features/transactions/presentation/screens/transactions_screen.dart';
import '../../features/wallets/presentation/screens/wallet_form_screen.dart';
import '../../features/wallets/presentation/screens/wallets_screen.dart';
import '../../shared/layout/responsive_scaffold.dart';
import '../../shared/widgets/widgets.dart';
import 'routes.dart';

const List<_TabConfig> _tabs = [
  _TabConfig(
    route: AppRoutes.overview,
    title: 'Tổng quan',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
  ),
  _TabConfig(
    route: AppRoutes.transactions,
    title: 'Giao dịch',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long_rounded,
  ),
  _TabConfig(
    route: AppRoutes.statistics,
    title: 'Thống kê',
    icon: Icons.pie_chart_outline_rounded,
    selectedIcon: Icons.pie_chart_rounded,
  ),
  _TabConfig(
    route: AppRoutes.budgets,
    title: 'Ngân sách',
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet_rounded,
  ),
  _TabConfig(
    route: AppRoutes.settings,
    title: 'Menu',
    icon: Icons.menu_rounded,
    selectedIcon: Icons.menu_open_rounded,
  ),
];

/// Notifier cầu nối giúp [GoRouter] phản ứng khi [authSessionProvider] thay đổi mà không dựng lại router.
class _AuthRouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Provider cung cấp [GoRouter] cho toàn ứng dụng SpendWise.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRouterRefreshNotifier();
  ref.listen<AuthSession>(authSessionProvider, (_, _) {
    refreshNotifier.notify();
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final session = ref.read(authSessionProvider);
      final location = state.matchedLocation;
      final isAuthRoute = location == AppRoutes.auth ||
          location == AppRoutes.forgotPassword ||
          location == AppRoutes.verifyEmail ||
          location == AppRoutes.resetPassword;

      final callbackErrorCode =
          state.uri.queryParameters['error_code'] ??
          state.uri.queryParameters['error'];
      if (callbackErrorCode != null && callbackErrorCode.isNotEmpty) {
        final mapped = AuthErrorMapper.mapCallbackError(
          errorCode: callbackErrorCode,
          errorDescription: state.uri.queryParameters['error_description'],
        );
        if (callbackErrorCode == 'otp_expired' &&
            location != AppRoutes.forgotPassword) {
          return AppRoutes.forgotPasswordPath(error: mapped.message);
        }
      }

      switch (session.status) {
        case AuthStatus.initializing:
          return location == AppRoutes.splash ? null : AppRoutes.splash;
        case AuthStatus.unauthenticated:
          if (location == AppRoutes.splash || !isAuthRoute) {
            return AppRoutes.auth;
          }
          return null;
        case AuthStatus.guest:
          if (location == AppRoutes.splash) {
            return AppRoutes.overview;
          }
          if (location == AppRoutes.auth) {
            final isUpgrade = state.uri.queryParameters['mode'] == 'upgrade';
            return isUpgrade ? null : AppRoutes.overview;
          }
          if (location == AppRoutes.resetPassword) {
            return AppRoutes.overview;
          }
          return null;
        case AuthStatus.authenticated:
          if (session.isPasswordRecovery) {
            return location == AppRoutes.resetPassword
                ? null
                : AppRoutes.resetPassword;
          }
          if (location == AppRoutes.splash || isAuthRoute) {
            return AppRoutes.overview;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'] ?? 'login';
          final email = state.uri.queryParameters['email'];
          final error = state.uri.queryParameters['error'];
          return AuthScreen(
            initialMode: mode,
            initialEmail: email,
            initialError: error,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => ForgotPasswordScreen(
          initialEmail: state.uri.queryParameters['email'],
          initialError: state.uri.queryParameters['error'],
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context, state) => VerifyEmailScreen(
          email: state.uri.queryParameters['email'] ?? '',
          initialError: state.uri.queryParameters['error'],
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => ResetPasswordScreen(
          initialError: state.uri.queryParameters['error'],
        ),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final index = _indexForLocation(state.matchedLocation);
          final currentTab = _tabs[index];

          return ResponsiveScaffold(
            title: currentTab.title,
            currentIndex: index,
            destinations: [
              for (final tab in _tabs)
                AppNavDestination(
                  label: tab.title,
                  icon: tab.icon,
                  selectedIcon: tab.selectedIcon,
                ),
            ],
            onDestinationSelected: (targetIndex) {
              context.go(_tabs[targetIndex].route);
            },
            body: child,
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.overview,
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.transactions,
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: AppRoutes.statistics,
            builder: (context, state) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: AppRoutes.budgets,
            builder: (context, state) => const BudgetsHubScreen(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.wallets,
        builder: (context, state) => const WalletsScreen(),
      ),
      GoRoute(
        path: AppRoutes.walletNew,
        builder: (context, state) => const WalletFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.walletEdit,
        builder: (context, state) => WalletFormScreen(
          walletId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: AppRoutes.categories,
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.categoryNew,
        builder: (context, state) {
          final typeParam = state.uri.queryParameters['type'];
          final initialType = typeParam == CategoryType.income.dbValue
              ? CategoryType.income
              : CategoryType.expense;
          return CategoryFormScreen(initialType: initialType);
        },
      ),
      GoRoute(
        path: AppRoutes.categoryEdit,
        builder: (context, state) => CategoryFormScreen(
          categoryId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: AppRoutes.transactionNew,
        builder: (context, state) {
          final typeParam = state.uri.queryParameters['type'];
          final initialType = typeParam == null
              ? TransactionType.expense
              : TransactionType.fromDbValue(typeParam);
          return TransactionFormScreen(initialType: initialType);
        },
      ),
      GoRoute(
        path: AppRoutes.transactionDetail,
        builder: (context, state) => TransactionDetailScreen(
          transactionId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.transactionEdit,
        builder: (context, state) => TransactionFormScreen(
          transactionId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: AppRoutes.goalDetail,
        builder: (context, state) => GoalDetailScreen(
          goalId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.splitBills,
        builder: (context, state) => const SplitBillsScreen(),
      ),
      GoRoute(
        path: AppRoutes.splitBillDetail,
        builder: (context, state) => SplitBillDetailScreen(
          billId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.exportData,
        builder: (context, state) => const ExportDataScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiAssistant,
        builder: (context, state) => AiAssistantScreen(
          initialTab: AiAssistantTab.fromQuery(
            state.uri.queryParameters['tab'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.devGallery,
        builder: (context, state) => const WidgetGalleryScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: AppErrorView(
        title: 'Không tìm thấy trang',
        message: 'Đường dẫn bạn truy cập không tồn tại hoặc đã thay đổi.',
        retryLabel: 'Về Tổng quan',
        onRetry: () => context.go(AppRoutes.overview),
      ),
    ),
  );
});

int _indexForLocation(String location) {
  for (var i = 0; i < _tabs.length; i++) {
    if (location == _tabs[i].route) return i;
  }
  return 0;
}

class _TabConfig {
  const _TabConfig({
    required this.route,
    required this.title,
    required this.icon,
    required this.selectedIcon,
  });

  final String route;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
}

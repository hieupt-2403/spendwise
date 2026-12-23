import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:spendwise/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';
import 'package:spendwise/features/wallets/presentation/providers/wallet_providers.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN');
  });

  final now = DateTime(2026, 12, 23, 10, 0);

  WalletWithBalance wallet({
    required String id,
    required String name,
    required int balance,
    bool isArchived = false,
  }) {
    return WalletWithBalance(
      wallet: WalletModel(
        id: id,
        userId: null,
        name: name,
        type: WalletType.cash,
        initialBalance: balance,
        colorHex: '#0F766E',
        iconKey: 'payments',
        isArchived: isArchived,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      ),
      currentBalance: balance,
      hasTransactions: false,
    );
  }

  CategoryModel category(String id, String name) => CategoryModel(
        id: id,
        userId: null,
        name: name,
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorHex: '#C2410C',
        isDefault: true,
        isArchived: false,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );

  Widget buildApp({
    required List<WalletWithBalance> activeWallets,
    List<WalletWithBalance> archivedWallets = const [],
    TransactionSummary summary = TransactionSummary.zero,
    List<TransactionModel> recent = const [],
    List<CategoryModel> categories = const [],
    Size size = const Size(420, 840),
  }) {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: [
        walletsProvider.overrideWith((_) => Stream.value(activeWallets)),
        archivedWalletsProvider
            .overrideWith((_) => Stream.value(archivedWallets)),
        categoriesProvider.overrideWith((_) => Stream.value(categories)),
        archivedCategoriesProvider.overrideWith((_) => Stream.value(const [])),
        currentMonthSummaryProvider.overrideWithValue(AsyncData(summary)),
        dashboardRecentTransactionsProvider
            .overrideWithValue(AsyncData(recent)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: const DashboardScreen(),
        ),
      ),
    );
  }

  testWidgets('hiển thị đúng tổng tài sản (bỏ qua ví lưu trữ), KPI và ẩn/hiện số dư',
      (tester) async {
    await tester.pumpWidget(
      buildApp(
        activeWallets: [
          wallet(id: 'w1', name: 'Tiền mặt', balance: 1000000),
          wallet(id: 'w2', name: 'Ngân hàng', balance: 4000000),
        ],
        archivedWallets: [
          wallet(id: 'w3', name: 'Ví cũ', balance: 500000, isArchived: true),
        ],
        summary: const TransactionSummary(
          totalIncome: 10000000,
          totalExpense: 3500000,
          count: 3,
        ),
        recent: [
          TransactionModel(
            id: 'tx1',
            type: TransactionType.expense,
            amount: 50000,
            walletId: 'w1',
            categoryId: 'c1',
            note: 'Cà phê',
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        ],
        categories: [category('c1', 'Ăn uống')],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('5.000.000\u00A0₫'), findsOneWidget);
    expect(find.text('+10.000.000\u00A0₫'), findsOneWidget);
    expect(find.text('-3.500.000\u00A0₫'), findsOneWidget);
    expect(find.text('+6.500.000\u00A0₫'), findsOneWidget);
    expect(find.text('Tiền mặt'), findsWidgets);
    expect(find.text('Ngân hàng'), findsOneWidget);
    expect(find.text('Ví cũ'), findsNothing);
    expect(find.text('Ăn uống'), findsOneWidget);

    // Toggle ẩn số dư
    await tester.tap(find.byTooltip('Ẩn số dư'));
    await tester.pump();
    expect(find.text('••••••\u00A0₫'), findsWidgets);
  });

  testWidgets('hiển thị trạng thái rỗng khi chưa có ví và giao dịch', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp(activeWallets: const []));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có ví nào'), findsOneWidget);
    expect(find.text('Chưa có giao dịch'), findsOneWidget);
  });

  testWidgets('hiển thị tốt trên màn hình Desktop rộng (> 1024dp)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      buildApp(
        activeWallets: [wallet(id: 'w1', name: 'Tiền mặt', balance: 2000000)],
        summary: const TransactionSummary(
          totalIncome: 5000000,
          totalExpense: 1000000,
          count: 2,
        ),
        size: const Size(1280, 800),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tổng số dư tài sản'), findsOneWidget);
    expect(find.text('Giao dịch gần đây'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

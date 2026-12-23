import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/features/auth/domain/auth_models.dart';
import 'package:spendwise/features/auth/presentation/providers/auth_providers.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:spendwise/features/settings/presentation/screens/settings_screen.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/wallets/presentation/providers/wallet_providers.dart';

class _GuestAuthSessionController extends AuthSessionController {
  @override
  AuthSession build() => const AuthSession.guest();
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN', null);
  });

  testWidgets('SpendWiseApp render 5 tab khung và mở được Widget Gallery', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authSessionProvider.overrideWith(_GuestAuthSessionController.new),
          categoriesCountProvider.overrideWith((ref) => Stream.value(10)),
          walletsProvider.overrideWith((ref) => Stream.value(const [])),
          archivedWalletsProvider.overrideWith((ref) => Stream.value(const [])),
          categoriesProvider.overrideWith((ref) => Stream.value(const [])),
          archivedCategoriesProvider.overrideWith((ref) => Stream.value(const [])),
          currentMonthSummaryProvider
              .overrideWithValue(const AsyncData(TransactionSummary.zero)),
          dashboardRecentTransactionsProvider
              .overrideWithValue(const AsyncData([])),
        ],
        child: const SpendWiseApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tổng số dư tài sản'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);

    await tester.tap(find.text('Menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('Cơ sở dữ liệu cục bộ sẵn sàng (10 danh mục).'),
      findsOneWidget,
    );
    expect(find.text('Widget Gallery'), findsOneWidget);

    await tester.ensureVisible(find.text('Widget Gallery'));
    await tester.pump();
    await tester.tap(find.text('Widget Gallery'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('1. Color Tokens & Palette'), findsOneWidget);
  });
}

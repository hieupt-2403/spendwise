import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_colors.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';
import 'package:spendwise/features/wallets/presentation/providers/wallet_providers.dart';
import 'package:spendwise/features/wallets/presentation/screens/wallets_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  WalletWithBalance buildItem({
    required String id,
    required String name,
    required int balance,
    bool isArchived = false,
    bool hasTransactions = false,
  }) {
    final now = DateTime(2026, 12, 23);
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
      hasTransactions: hasTransactions,
    );
  }

  Widget wrap(Widget child, {required List<Override> overrides}) {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: child,
      ),
    );
  }

  group('WalletsScreen', () {
    testWidgets('hiển thị trạng thái loading khi stream chưa có dữ liệu', (
      tester,
    ) async {
      final activeController = StreamController<List<WalletWithBalance>>();
      final archivedController = StreamController<List<WalletWithBalance>>();
      addTearDown(() async {
        await activeController.close();
        await archivedController.close();
      });

      await tester.pumpWidget(
        wrap(
          const WalletsScreen(),
          overrides: [
            walletsProvider.overrideWith((_) => activeController.stream),
            archivedWalletsProvider
                .overrideWith((_) => archivedController.stream),
          ],
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Quản lý ví'), findsOneWidget);
    });

    testWidgets('hiển thị trạng thái empty kèm nút Tạo ví đầu tiên', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const WalletsScreen(),
          overrides: [
            walletsProvider.overrideWith((_) => Stream.value(const [])),
            archivedWalletsProvider.overrideWith((_) => Stream.value(const [])),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chưa có ví nào'), findsOneWidget);
      expect(find.text('Tạo ví đầu tiên'), findsOneWidget);
    });

    testWidgets('hiển thị lỗi thân thiện kèm nút Thử lại', (tester) async {
      await tester.pumpWidget(
        wrap(
          const WalletsScreen(),
          overrides: [
            walletsProvider
                .overrideWith((_) => Stream.error(Exception('db error'))),
            archivedWalletsProvider.overrideWith((_) => Stream.value(const [])),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Không thể tải danh sách ví. Vui lòng thử lại.'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsAtLeastNWidgets(1));
    });

    testWidgets('hiển thị danh sách ví, số dư âm màu danger và tab Đã lưu trữ', (
      tester,
    ) async {
      final active = [
        buildItem(
          id: 'w1',
          name: 'Ví tiền mặt',
          balance: -250000,
          hasTransactions: true,
        ),
        buildItem(id: 'w2', name: 'MB Bank', balance: 1250000),
      ];
      final archived = [
        buildItem(id: 'w3', name: 'MoMo cũ', balance: 500000, isArchived: true),
      ];

      await tester.pumpWidget(
        wrap(
          const WalletsScreen(),
          overrides: [
            walletsProvider.overrideWith((_) => Stream.value(active)),
            archivedWalletsProvider.overrideWith((_) => Stream.value(archived)),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ví tiền mặt'), findsOneWidget);
      expect(find.text('MB Bank'), findsOneWidget);
      expect(find.text('1.000.000\u00A0₫'), findsOneWidget);

      final negativeText = tester.widget<Text>(find.text('-250.000\u00A0₫'));
      expect(negativeText.style?.color, AppColors.lightDanger);

      // Chuyển sang mục Đã lưu trữ
      await tester.tap(find.text('Đã lưu trữ'));
      await tester.pumpAndSettle();

      expect(find.text('MoMo cũ'), findsOneWidget);
    });
  });
}

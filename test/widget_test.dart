import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/features/auth/domain/auth_models.dart';
import 'package:spendwise/features/auth/presentation/providers/auth_providers.dart';
import 'package:spendwise/features/settings/presentation/screens/settings_screen.dart';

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
        ],
        child: const SpendWiseApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tổng quan — Đang phát triển'), findsOneWidget);
    expect(find.text('Cài đặt'), findsOneWidget);

    await tester.tap(find.text('Cài đặt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('Cơ sở dữ liệu cục bộ sẵn sàng (10 danh mục).'),
      findsOneWidget,
    );
    expect(find.text('Widget Gallery'), findsOneWidget);

    await tester.tap(find.text('Widget Gallery'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('1. Color Tokens & Palette'), findsOneWidget);
  });
}

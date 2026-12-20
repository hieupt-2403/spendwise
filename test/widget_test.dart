import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/core/database/app_database.dart';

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

    final testDb = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() => testDb.categoriesDao.getAll());
    addTearDown(() async {
      await tester.runAsync(() => testDb.close());
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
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

    expect(find.text('Widget Gallery'), findsOneWidget);

    await tester.tap(find.text('Widget Gallery'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('1. Color Tokens & Palette'), findsOneWidget);
  });
}

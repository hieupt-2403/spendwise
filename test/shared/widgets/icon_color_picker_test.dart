import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/shared/widgets/app_icon_registry.dart';
import 'package:spendwise/shared/widgets/color_picker.dart';
import 'package:spendwise/shared/widgets/icon_picker.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget wrap(Widget child, {bool dark = false}) {
    return MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('IconPicker & ColorPicker', () {
    testWidgets('ColorPicker hiển thị 12 màu và gọi onSelected', (tester) async {
      String? picked;

      await tester.pumpWidget(
        wrap(
          ColorPicker(
            selectedColorHex: ColorPicker.hexPalette.first,
            onSelected: (hex) => picked = hex,
          ),
        ),
      );

      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Màu ${ColorPicker.hexPalette[6]}'));
      expect(picked, ColorPicker.hexPalette[6]);
    });

    testWidgets('IconPicker hiển thị danh sách icon và hỗ trợ Dark mode', (
      tester,
    ) async {
      String? picked;

      await tester.pumpWidget(
        wrap(
          IconPicker(
            selectedIconKey: 'payments',
            icons: AppIconRegistry.walletIcons,
            accentColorHex: ColorPicker.hexPalette[6],
            onSelected: (key) => picked = key,
          ),
          dark: true,
        ),
      );

      expect(find.byIcon(Icons.payments_rounded), findsOneWidget);
      expect(find.byIcon(Icons.account_balance_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.account_balance_rounded));
      expect(picked, 'account_balance');
    });
  });
}

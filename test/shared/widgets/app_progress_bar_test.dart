import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:spendwise/core/theme/app_colors.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/shared/widgets/app_progress_bar.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Color? extractFillColor(WidgetTester tester) {
    final container = tester.widget<Container>(
      find.byKey(const Key('app_progress_bar_fill')),
    );
    final decoration = container.decoration as BoxDecoration?;
    return decoration?.color;
  }

  Widget wrapWithTheme(Widget child, {bool dark = false}) {
    return MaterialApp(
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
    );
  }

  group('AppProgressBar', () {
    testWidgets('dưới 80% dùng màu primary', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const AppProgressBar(
            label: 'Ăn uống',
            progress: 0.79,
            spentAmount: 790000,
            limitAmount: 1000000,
          ),
        ),
      );

      expect(extractFillColor(tester), AppColors.lightPrimary);
      expect(find.text('79%'), findsOneWidget);
    });

    testWidgets('từ 80% đến dưới 100% đổi sang màu warning', (tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const AppProgressBar(
            label: 'Di chuyển',
            progress: 0.80,
            spentAmount: 800000,
            limitAmount: 1000000,
          ),
        ),
      );

      expect(extractFillColor(tester), AppColors.lightWarning);
      expect(find.text('80%'), findsOneWidget);

      await tester.pumpWidget(
        wrapWithTheme(
          const AppProgressBar(
            label: 'Di chuyển',
            progress: 0.95,
          ),
          dark: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(extractFillColor(tester), AppColors.darkWarning);
    });

    testWidgets('từ 100% trở lên đổi sang màu danger và hiện số vượt mức', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const AppProgressBar(
            label: 'Mua sắm',
            progress: 1.0,
            spentAmount: 1000000,
            limitAmount: 1000000,
          ),
        ),
      );

      expect(extractFillColor(tester), AppColors.lightDanger);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Vượt 0\u00A0₫'), findsOneWidget);

      await tester.pumpWidget(
        wrapWithTheme(
          const AppProgressBar(
            label: 'Mua sắm',
            progress: 1.25,
            spentAmount: 1250000,
            limitAmount: 1000000,
          ),
          dark: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(extractFillColor(tester), AppColors.darkDanger);
      expect(find.text('125%'), findsOneWidget);
      expect(find.text('Vượt 250.000\u00A0₫'), findsOneWidget);
    });
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/shared/widgets/app_button.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget wrapWithTheme(Widget child) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppButton', () {
    testWidgets('hiển thị đầy đủ 4 variant và phản hồi khi nhấn', (
      tester,
    ) async {
      var tapCount = 0;

      await tester.pumpWidget(
        wrapWithTheme(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(
                label: 'Primary',
                onPressed: () => tapCount++,
              ),
              AppButton(
                label: 'Secondary',
                variant: AppButtonVariant.secondary,
                onPressed: () => tapCount++,
              ),
              AppButton(
                label: 'Text',
                variant: AppButtonVariant.text,
                onPressed: () => tapCount++,
              ),
              AppButton(
                label: 'Danger',
                variant: AppButtonVariant.danger,
                onPressed: () => tapCount++,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Primary'), findsOneWidget);
      expect(find.text('Secondary'), findsOneWidget);
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('Danger'), findsOneWidget);

      await tester.tap(find.text('Primary'));
      await tester.tap(find.text('Danger'));
      expect(tapCount, 2);
    });

    testWidgets('không cho phép nhấn khi disabled hoặc đang loading', (
      tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        wrapWithTheme(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppButton(
                label: 'Disabled',
                onPressed: null,
              ),
              AppButton(
                label: 'Loading',
                isLoading: true,
                onPressed: () => tapped = true,
              ),
            ],
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Loading'));
      await tester.tap(find.text('Disabled'));
      expect(tapped, isFalse);
    });
  });
}

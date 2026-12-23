import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/shared/widgets/app_amount_field.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
    );
  }

  testWidgets('định dạng VND khi nhập liên tiếp và không văng assertion', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    int? latestAmount;

    await tester.pumpWidget(
      wrap(
        AppAmountField(
          controller: controller,
          label: 'Số tiền',
          onAmountChanged: (v) => latestAmount = v,
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '1250000');
    await tester.pump();

    expect(controller.text, '1.250.000');
    expect(controller.value.composing, TextRange.empty);
    expect(
      controller.selection.end,
      inInclusiveRange(0, controller.text.length),
    );
    expect(latestAmount, 1250000);
  });

  testWidgets('xử lý an toàn composing range và ký tự không phải số', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      wrap(
        AppAmountField(
          controller: controller,
          label: 'Số tiền',
        ),
      ),
    );

    final field = find.byType(TextFormField);
    await tester.tap(field);
    await tester.pump();

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '50abc000',
        selection: TextSelection.collapsed(offset: 8),
        composing: TextRange(start: 0, end: 8),
      ),
    );
    await tester.pump();

    expect(controller.text, '50.000');
    expect(controller.value.composing, TextRange.empty);
    expect(
      controller.selection.end,
      inInclusiveRange(0, controller.text.length),
    );
  });

  testWidgets('xử lý an toàn khi xóa hết và khi dán chuỗi quá 12 chữ số', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      wrap(
        AppAmountField(
          controller: controller,
          label: 'Số tiền',
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '100000');
    await tester.pump();
    expect(controller.text, '100.000');

    // Nhập vượt 12 chữ số phải giữ nguyên giá trị cũ thay vì xóa trắng.
    await tester.enterText(find.byType(TextFormField), '1234567890123');
    await tester.pump();
    expect(controller.text, '100.000');

    await tester.enterText(find.byType(TextFormField), '');
    await tester.pump();
    expect(controller.text, '');
    expect(controller.selection.end, 0);
  });

  testWidgets('giữ đúng vị trí con trỏ khi sửa ở giữa chuỗi số', (
    tester,
  ) async {
    final controller = TextEditingController.fromValue(
      const TextEditingValue(
        text: '1.000',
        selection: TextSelection.collapsed(offset: 5),
        composing: TextRange.empty,
      ),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      wrap(
        AppAmountField(
          controller: controller,
          label: 'Số tiền',
        ),
      ),
    );

    await tester.tap(find.byType(TextFormField));
    await tester.pump();

    // Chèn '5' ngay sau '1' -> '15.000', con trỏ ở sau chữ số thứ 2 ('15').
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '15.000',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange.empty,
      ),
    );
    await tester.pump();

    expect(controller.text, '15.000');
    expect(controller.selection.end, 2);
  });
}

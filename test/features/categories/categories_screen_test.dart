import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/categories/presentation/screens/categories_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  CategoryModel buildCategory({
    required String id,
    required String name,
    required CategoryType type,
    bool isDefault = false,
    bool isArchived = false,
  }) {
    final now = DateTime(2026, 12, 23);
    return CategoryModel(
      id: id,
      userId: null,
      name: name,
      type: type,
      iconKey: 'category',
      colorHex: '#475569',
      isDefault: isDefault,
      isArchived: isArchived,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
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

  group('CategoriesScreen', () {
    testWidgets('hiển thị 2 tab Chi/Thu và khóa danh mục Khác', (tester) async {
      final expenseOther = buildCategory(
        id: kDefaultOtherExpenseCategoryId,
        name: 'Khác',
        type: CategoryType.expense,
        isDefault: true,
      );
      final incomeSalary = buildCategory(
        id: '00000000-0000-4000-8000-000000000008',
        name: 'Lương',
        type: CategoryType.income,
        isDefault: true,
      );

      await tester.pumpWidget(
        wrap(
          const CategoriesScreen(),
          overrides: [
            expenseCategoriesProvider
                .overrideWith((_) => Stream.value([expenseOther])),
            incomeCategoriesProvider
                .overrideWith((_) => Stream.value([incomeSalary])),
            archivedCategoriesProvider
                .overrideWith((_) => Stream.value(const [])),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // US2-AS8: chỉ còn duy nhất "Khác" vẫn hiện gợi ý tạo mới
      expect(find.text('Khác'), findsOneWidget);
      expect(find.text('Hệ thống - Bắt buộc'), findsOneWidget);
      expect(find.text('Chỉ còn danh mục "Khác"'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

      // Chuyển sang tab Thu
      await tester.tap(find.text('Thu'));
      await tester.pumpAndSettle();
      expect(find.text('Lương'), findsOneWidget);
    });

    testWidgets('hiển thị lỗi thân thiện kèm nút Thử lại và bộ lọc Đã lưu trữ', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const CategoriesScreen(),
          overrides: [
            expenseCategoriesProvider
                .overrideWith((_) => Stream.error(Exception('fail'))),
            incomeCategoriesProvider.overrideWith((_) => Stream.value(const [])),
            archivedCategoriesProvider
                .overrideWith((_) => Stream.value(const [])),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Không thể tải danh sách danh mục. Vui lòng thử lại.'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsOneWidget);

      await tester.tap(find.text('Đã lưu trữ'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có danh mục đã lưu trữ'), findsOneWidget);
    });
  });
}

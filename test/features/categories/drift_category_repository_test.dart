import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/utils/uuid_generator.dart';
import 'package:spendwise/features/categories/data/drift_category_repository.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';

void main() {
  late AppDatabase db;
  late DriftCategoryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftCategoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('DriftCategoryRepository', () {
    test('seed đủ 11 danh mục mặc định gồm Khác cho cả Chi và Thu', () async {
      final all = await repo.watchActiveCategories().first;
      expect(all.length, 11);
      expect(all.any((c) => c.id == kDefaultOtherExpenseCategoryId), isTrue);
      expect(all.any((c) => c.id == kDefaultOtherIncomeCategoryId), isTrue);
    });

    test('chặn ẩn, xóa và đổi loại danh mục Khác; chặn xóa danh mục mặc định khác', () async {
      expect(
        (await repo.archiveCategory(kDefaultOtherExpenseCategoryId)).isFailure,
        isTrue,
      );
      expect(
        (await repo.archiveCategory(kDefaultOtherIncomeCategoryId)).isFailure,
        isTrue,
      );
      expect(
        (await repo.deleteCategory(kDefaultOtherExpenseCategoryId)).isFailure,
        isTrue,
      );
      expect(
        (await repo.updateCategory(
          id: kDefaultOtherExpenseCategoryId,
          name: 'Khác',
          colorHex: '#475569',
          iconKey: 'category',
          type: CategoryType.income,
        ))
            .isFailure,
        isTrue,
      );

      // Ăn uống (mặc định nhưng không phải Khác): cấm xóa, cho ẩn và khôi phục
      const foodId = '00000000-0000-4000-8000-000000000001';
      expect((await repo.deleteCategory(foodId)).isFailure, isTrue);
      expect((await repo.archiveCategory(foodId)).isSuccess, isTrue);
      expect((await repo.restoreCategory(foodId)).isSuccess, isTrue);
    });

    test('chặn trùng tên cùng loại, cho phép trùng khác loại và chặn xóa/đổi loại khi đã dùng', () async {
      // Độ dài > 24 ký tự
      expect(
        (await repo.createCategory(
          name: 'A' * 25,
          type: CategoryType.expense,
          colorHex: '#C2410C',
          iconKey: 'local_cafe',
        ))
            .isFailure,
        isTrue,
      );

      // Trùng tên trong Chi (Ăn uống)
      expect(
        (await repo.createCategory(
          name: '  ăn uống  ',
          type: CategoryType.expense,
          colorHex: '#C2410C',
          iconKey: 'restaurant',
        ))
            .isFailure,
        isTrue,
      );

      // Tạo "Quà tặng" ở cả Chi và Thu -> hợp lệ
      final giftExpense = await repo.createCategory(
        name: 'Quà tặng',
        type: CategoryType.expense,
        colorHex: '#DB2777',
        iconKey: 'redeem',
      );
      final giftIncome = await repo.createCategory(
        name: 'Quà tặng',
        type: CategoryType.income,
        colorHex: '#15803D',
        iconKey: 'redeem',
      );
      expect(giftExpense.isSuccess, isTrue);
      expect(giftIncome.isSuccess, isTrue);

      final cat = giftExpense.dataOrNull!;
      // Tạo ví và giao dịch gắn với danh mục "Quà tặng" (Chi)
      final walletId = UuidGenerator.v4();
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: walletId,
          name: 'Ví chính',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
        ),
      );
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: UuidGenerator.v4(),
          type: 'expense',
          amount: 100000,
          walletId: walletId,
          categoryId: Value(cat.id),
          occurredAt: DateTime(2026, 12, 23),
        ),
      );

      // Chặn đổi loại và chặn xóa danh mục tùy chỉnh đã có giao dịch
      expect(
        (await repo.updateCategory(
          id: cat.id,
          name: cat.name,
          colorHex: cat.colorHex,
          iconKey: cat.iconKey,
          type: CategoryType.income,
        ))
            .isFailure,
        isTrue,
      );
      expect((await repo.deleteCategory(cat.id)).isFailure, isTrue);

      // Ẩn -> tạo lại trùng tên -> khôi phục bị chặn
      expect((await repo.archiveCategory(cat.id)).isSuccess, isTrue);
      expect(
        (await repo.createCategory(
          name: 'Quà tặng',
          type: CategoryType.expense,
          colorHex: '#DB2777',
          iconKey: 'redeem',
        ))
            .isSuccess,
        isTrue,
      );
      expect((await repo.restoreCategory(cat.id)).isFailure, isTrue);
    });
  });
}

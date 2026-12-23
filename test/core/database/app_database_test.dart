import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/utils/uuid_generator.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AppDatabase (Drift In-Memory)', () {
    test('tự động seed 11 danh mục mặc định khi tạo DB lần đầu', () async {
      final categories = await db.categoriesDao.getAll();
      expect(categories.length, 11);
      expect(categories.any((c) => c.name == 'Ăn uống'), isTrue);
      expect(categories.any((c) => c.name == 'Lương'), isTrue);
      expect(
        categories.any((c) => c.name == 'Khác' && c.type == 'expense'),
        isTrue,
      );
      expect(
        categories.any((c) => c.name == 'Khác' && c.type == 'income'),
        isTrue,
      );
    });

    test('tạo ví, thêm thu/chi/chuyển khoản, tính số dư đúng và soft delete', () async {
      final cashId = UuidGenerator.v4();
      final bankId = UuidGenerator.v4();
      final now = DateTime(2026, 12, 20, 10, 0);

      // Tạo 2 ví: Tiền mặt (1.000.000 ₫) và Ngân hàng (5.000.000 ₫)
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: cashId,
          name: 'Tiền mặt',
          type: 'cash',
          initialBalance: const Value(1000000),
          color: '#0F766E',
          icon: 'payments',
        ),
      );
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: bankId,
          name: 'Ngân hàng',
          type: 'bank',
          initialBalance: const Value(5000000),
          color: '#1D4ED8',
          icon: 'account_balance',
        ),
      );

      const salaryCatId = '00000000-0000-4000-8000-000000000008';
      const foodCatId = '00000000-0000-4000-8000-000000000001';

      // 1. Thu +2.000.000 vào Ngân hàng -> 7.000.000
      final incomeTxId = UuidGenerator.v4();
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: incomeTxId,
          type: 'income',
          amount: 2000000,
          walletId: bankId,
          categoryId: const Value(salaryCatId),
          occurredAt: now,
          note: const Value('Thưởng dự án'),
        ),
      );

      // 2. Chi -150.000 từ Tiền mặt -> 850.000
      final expenseTxId = UuidGenerator.v4();
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: expenseTxId,
          type: 'expense',
          amount: 150000,
          walletId: cashId,
          categoryId: const Value(foodCatId),
          occurredAt: now,
          note: const Value('Ăn trưa'),
        ),
      );

      // 3. Chuyển khoản 500.000 từ Ngân hàng sang Tiền mặt
      // Ngân hàng: 7.000.000 - 500.000 = 6.500.000
      // Tiền mặt: 850.000 + 500.000 = 1.350.000
      final transferTxId = UuidGenerator.v4();
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: transferTxId,
          type: 'transfer',
          amount: 500000,
          walletId: bankId,
          toWalletId: Value(cashId),
          occurredAt: now,
          note: const Value('Rút tiền mặt'),
        ),
      );

      expect(await db.walletsDao.computeBalance(bankId), 6500000);
      expect(await db.walletsDao.computeBalance(cashId), 1350000);

      // 4. Kiểm tra soft delete giao dịch chi 150.000 -> Tiền mặt hoàn lại 1.500.000
      await db.transactionsDao.softDelete(expenseTxId);

      final activeTxs = await db.transactionsDao.watchAll().first;
      expect(activeTxs.length, 2);
      expect(activeTxs.any((t) => t.id == expenseTxId), isFalse);
      expect(await db.walletsDao.computeBalance(cashId), 1500000);

      // 5. Kiểm tra soft delete ví -> không còn trong watchAll nhưng vẫn giữ trong DB
      await db.walletsDao.softDelete(cashId);
      final activeWallets = await db.walletsDao.watchAll().first;
      expect(activeWallets.length, 1);
      expect(activeWallets.first.id, bankId);
    });

    test('ràng buộc CHECK chặn transfer cùng ví hoặc thiếu category cho expense', () async {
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

      await expectLater(
        () => db.transactionsDao.insertTransaction(
          TransactionsCompanion.insert(
            id: UuidGenerator.v4(),
            type: 'transfer',
            amount: 100000,
            walletId: walletId,
            toWalletId: Value(walletId),
            occurredAt: DateTime.now(),
          ),
        ),
        throwsException,
      );

      await expectLater(
        () => db.transactionsDao.insertTransaction(
          TransactionsCompanion.insert(
            id: UuidGenerator.v4(),
            type: 'expense',
            amount: 100000,
            walletId: walletId,
            occurredAt: DateTime.now(),
          ),
        ),
        throwsException,
      );
    });
  });
}

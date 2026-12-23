import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/categories/data/drift_category_repository.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/transactions/data/drift_transaction_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/wallets/data/drift_wallet_repository.dart';
import 'package:spendwise/features/wallets/domain/wallet_balance_calculator.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  late AppDatabase db;
  late DriftWalletRepository walletRepo;
  late DriftCategoryRepository categoryRepo;
  late DriftTransactionRepository txRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    walletRepo = DriftWalletRepository(db);
    categoryRepo = DriftCategoryRepository(db);
    txRepo = DriftTransactionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> createWallet(String name, int initialBalance) async {
    final res = await walletRepo.createWallet(
      name: name,
      type: WalletType.cash,
      initialBalance: initialBalance,
      colorHex: '#0F766E',
      iconKey: 'payments',
    );
    return res.dataOrNull!.id;
  }

  Future<String> getCategoryId(CategoryType type) async {
    final list = await categoryRepo.watchActiveCategories(type: type).first;
    return list.first.id;
  }

  group('DriftTransactionRepository - Chi/Thu & Validation', () {
    test('thêm chi/thu cập nhật đúng số dư ví và tổng tài sản', () async {
      final walletId = await createWallet('Tiền mặt', 1000000);
      final expenseCat = await getCategoryId(CategoryType.expense);
      final incomeCat = await getCategoryId(CategoryType.income);

      final expRes = await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 250000,
        walletId: walletId,
        categoryId: expenseCat,
        occurredAt: DateTime.now(),
        note: 'Ăn trưa',
      );
      expect(expRes.isSuccess, isTrue);

      final incRes = await txRepo.createTransaction(
        type: TransactionType.income,
        amount: 500000,
        walletId: walletId,
        categoryId: incomeCat,
        occurredAt: DateTime.now(),
        note: 'Thưởng dự án',
      );
      expect(incRes.isSuccess, isTrue);

      final wallets = await walletRepo.watchActiveWallets().first;
      expect(wallets.single.currentBalance, 1250000);
      expect(calculateTotalAssets(wallets), 1250000);
    });

    test('sửa số tiền & đổi ví cập nhật số dư đúng cả hai ví', () async {
      final w1 = await createWallet('Ví A', 1000000);
      final w2 = await createWallet('Ví B', 500000);
      final expenseCat = await getCategoryId(CategoryType.expense);

      final created = (await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 200000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: DateTime.now(),
      ))
          .dataOrNull!;

      final updated = await txRepo.updateTransaction(
        id: created.id,
        amount: 350000,
        walletId: w2,
        categoryId: expenseCat,
        occurredAt: DateTime.now(),
        note: 'Đã đổi ví',
      );
      expect(updated.isSuccess, isTrue);

      final w1Data = await walletRepo.watchWalletById(w1).first;
      final w2Data = await walletRepo.watchWalletById(w2).first;
      expect(w1Data!.currentBalance, 1000000);
      expect(w2Data!.currentBalance, 150000);
    });

    test('sửa giao dịch cũ thuộc ví hoặc danh mục đã lưu trữ vẫn giữ nguyên được', () async {
      final w1 = await createWallet('Ví cũ', 1000000);
      final expenseCat = await getCategoryId(CategoryType.expense);

      final created = (await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 100000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: DateTime.now(),
        note: 'Ghi chú ban đầu',
      ))
          .dataOrNull!;

      await walletRepo.archiveWallet(w1);
      await categoryRepo.archiveCategory(expenseCat);

      final updated = await txRepo.updateTransaction(
        id: created.id,
        amount: 120000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: created.occurredAt,
        note: 'Ghi chú đã sửa',
      );
      expect(updated.isSuccess, isTrue);
      expect(updated.dataOrNull!.walletId, w1);
      expect(updated.dataOrNull!.categoryId, expenseCat);
      expect(updated.dataOrNull!.amount, 120000);
      expect(updated.dataOrNull!.note, 'Ghi chú đã sửa');
    });

    test('xóa mềm giao dịch hoàn lại số dư và giữ nguyên attachmentPath', () async {
      final w1 = await createWallet('Tiền mặt', 500000);
      final expenseCat = await getCategoryId(CategoryType.expense);

      final created = (await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 150000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: DateTime.now(),
        attachmentPath: '/mock/receipts/abc.jpg',
      ))
          .dataOrNull!;

      final delRes = await txRepo.deleteTransaction(created.id);
      expect(delRes.isSuccess, isTrue);

      final w1Data = await walletRepo.watchWalletById(w1).first;
      expect(w1Data!.currentBalance, 500000);

      final rawRow = await (db.select(db.transactions)
            ..where((t) => t.id.equals(created.id)))
          .getSingle();
      expect(rawRow.deletedAt, isNotNull);
      expect(rawRow.attachmentPath, '/mock/receipts/abc.jpg');
    });

    test('chặn số tiền <= 0, vượt giới hạn, ngày tương lai và ghi chú > 200 ký tự', () async {
      final w1 = await createWallet('Tiền mặt', 500000);
      final expenseCat = await getCategoryId(CategoryType.expense);
      final now = DateTime.now();

      final zero = await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 0,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: now,
      );
      expect(zero.isFailure, isTrue);

      final negative = await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: -1000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: now,
      );
      expect(negative.isFailure, isTrue);

      final tooBig = await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: TransactionConstraints.maxAmount + 1,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: now,
      );
      expect(tooBig.isFailure, isTrue);

      final future = await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 10000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: now.add(const Duration(days: 2)),
      );
      expect(future.isFailure, isTrue);

      final longNote = await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 10000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: now,
        note: 'a' * 201,
      );
      expect(longNote.isFailure, isTrue);
    });

    test('khóa đổi loại khi sửa và lưu/đọc ví & danh mục gần nhất', () async {
      final w1 = await createWallet('Ví 1', 1000000);
      final expenseCat = await getCategoryId(CategoryType.expense);
      final incomeCat = await getCategoryId(CategoryType.income);

      final created = (await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 50000,
        walletId: w1,
        categoryId: expenseCat,
        occurredAt: DateTime.now(),
      ))
          .dataOrNull!;

      final lastUsed = await txRepo.getLastUsedSelection(TransactionType.expense);
      expect(lastUsed?.walletId, w1);
      expect(lastUsed?.secondaryId, expenseCat);

      // Thử sửa bằng category của income -> bị chặn
      final wrongType = await txRepo.updateTransaction(
        id: created.id,
        amount: 50000,
        walletId: w1,
        categoryId: incomeCat,
        occurredAt: DateTime.now(),
      );
      expect(wrongType.isFailure, isTrue);
    });
  });

  group('DriftTransactionRepository - Chuyển khoản nội bộ (US2)', () {
    test('chuyển khoản giữa 2 ví khác nhau, không tính thu/chi, tổng tài sản không đổi', () async {
      final w1 = await createWallet('Ví nguồn', 1000000);
      final w2 = await createWallet('Ví đích', 200000);

      final res = await txRepo.createTransaction(
        type: TransactionType.transfer,
        amount: 400000,
        walletId: w1,
        toWalletId: w2,
        occurredAt: DateTime.now(),
        note: 'Nạp ví điện tử',
      );
      expect(res.isSuccess, isTrue);

      final wallets = await walletRepo.watchActiveWallets().first;
      expect(calculateTotalAssets(wallets), 1200000);

      final w1Data = await walletRepo.watchWalletById(w1).first;
      final w2Data = await walletRepo.watchWalletById(w2).first;
      expect(w1Data!.currentBalance, 600000);
      expect(w2Data!.currentBalance, 600000);

      final summary = await db.transactionsDao.computeSummaryFiltered();
      expect(summary.totalIncome, 0);
      expect(summary.totalExpense, 0);
      expect(summary.count, 1);

      // Xóa mềm hoàn lại cả 2 phía
      await txRepo.deleteTransaction(res.dataOrNull!.id);
      expect((await walletRepo.watchWalletById(w1).first)!.currentBalance, 1000000);
      expect((await walletRepo.watchWalletById(w2).first)!.currentBalance, 200000);
    });

    test('chặn chuyển khoản cùng 1 ví và cho phép ví nguồn xuống số dư âm', () async {
      final w1 = await createWallet('Ví A', 100000);
      final w2 = await createWallet('Ví B', 0);

      final sameWallet = await txRepo.createTransaction(
        type: TransactionType.transfer,
        amount: 50000,
        walletId: w1,
        toWalletId: w1,
        occurredAt: DateTime.now(),
      );
      expect(sameWallet.isFailure, isTrue);

      final overdraft = await txRepo.createTransaction(
        type: TransactionType.transfer,
        amount: 250000,
        walletId: w1,
        toWalletId: w2,
        occurredAt: DateTime.now(),
      );
      expect(overdraft.isSuccess, isTrue);
      expect((await walletRepo.watchWalletById(w1).first)!.currentBalance, -150000);
      expect((await walletRepo.watchWalletById(w2).first)!.currentBalance, 250000);
    });
  });

  group('DriftTransactionRepository - Tìm kiếm, Lọc & Phân trang (US4)', () {
    test('tìm không dấu trên ghi chú & tên danh mục, kết hợp AND và chuyển khoản', () async {
      final w1 = await createWallet('MB Bank', 2000000);
      final w2 = await createWallet('Tiền mặt', 500000);
      final allCats = await categoryRepo.watchActiveCategories().first;
      final foodCat = allCats.firstWhere((c) => c.name == 'Ăn uống');
      final catNames = {for (final c in allCats) c.id: c.name};

      await txRepo.createTransaction(
        type: TransactionType.expense,
        amount: 65000,
        walletId: w1,
        categoryId: foodCat.id,
        occurredAt: DateTime.now(),
        note: 'Cà phê sáng với nhóm',
      );
      await txRepo.createTransaction(
        type: TransactionType.transfer,
        amount: 300000,
        walletId: w1,
        toWalletId: w2,
        occurredAt: DateTime.now(),
        note: 'Rút tiền mặt',
      );

      // Tìm theo ghi chú không dấu
      final noteSearch = await txRepo.getTransactionsPage(
        filter: const TransactionFilter(keyword: 'ca phe'),
        categoryNamesById: catNames,
      );
      expect(noteSearch.dataOrNull!.totalCount, 1);
      expect(noteSearch.dataOrNull!.items.first.note, 'Cà phê sáng với nhóm');

      // Tìm theo tên danh mục không dấu
      final catSearch = await txRepo.getTransactionsPage(
        filter: const TransactionFilter(keyword: 'an uong'),
        categoryNamesById: catNames,
      );
      expect(catSearch.dataOrNull!.totalCount, 1);

      // Lọc theo ví w2 -> phải khớp cả chuyển khoản có w2 là ví đích
      final walletFilter = await txRepo.getTransactionsPage(
        filter: TransactionFilter(walletIds: {w2}),
      );
      expect(walletFilter.dataOrNull!.totalCount, 1);
      expect(walletFilter.dataOrNull!.items.first.isTransfer, isTrue);

      // Lọc theo danh mục -> mặc định loại trừ chuyển khoản
      final catFilter = await txRepo.getTransactionsPage(
        filter: TransactionFilter(categoryIds: {foodCat.id}),
      );
      expect(catFilter.dataOrNull!.totalCount, 1);
      expect(catFilter.dataOrNull!.items.first.isTransfer, isFalse);
    });

    test('lọc được theo ví/danh mục đã lưu trữ và phân trang 30 mục/trang với 2.000 bản ghi', () async {
      final w1 = await createWallet('Ví lưu trữ', 5000000);
      final expenseCat = await getCategoryId(CategoryType.expense);
      final nowUtc = DateTime.now().toUtc();

      await db.batch((b) {
        b.insertAll(
          db.transactions,
          [
            for (var i = 0; i < 2000; i++)
              TransactionsCompanion.insert(
                id: 'tx-$i',
                type: 'expense',
                amount: 1000,
                walletId: w1,
                categoryId: Value(expenseCat),
                occurredAt: nowUtc.subtract(Duration(minutes: i)),
              ),
          ],
        );
      });

      await walletRepo.archiveWallet(w1);

      final page0 = await txRepo.getTransactionsPage(
        filter: TransactionFilter(walletIds: {w1}),
        page: 0,
        pageSize: 30,
      );
      expect(page0.isSuccess, isTrue);
      expect(page0.dataOrNull!.items.length, 30);
      expect(page0.dataOrNull!.totalCount, 2000);
      expect(page0.dataOrNull!.hasMore, isTrue);
      expect(page0.dataOrNull!.summary.totalExpense, 2000000);

      final lastPage = await txRepo.getTransactionsPage(
        filter: TransactionFilter(walletIds: {w1}),
        page: 66,
        pageSize: 30,
      );
      expect(lastPage.dataOrNull!.items.length, 20);
      expect(lastPage.dataOrNull!.hasMore, isFalse);
    });
  });
}

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/categories/data/drift_category_repository.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/transactions/data/drift_transaction_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:spendwise/features/wallets/data/drift_wallet_repository.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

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

  test('6 reporting providers trả số liệu chính xác và loại trừ transfer', () async {
    final w1 = (await walletRepo.createWallet(
      name: 'Ví 1',
      type: WalletType.cash,
      initialBalance: 5000000,
      colorHex: '#0F766E',
      iconKey: 'payments',
    ))
        .dataOrNull!
        .id;
    final w2 = (await walletRepo.createWallet(
      name: 'Ví 2',
      type: WalletType.bank,
      initialBalance: 0,
      colorHex: '#0369A1',
      iconKey: 'account_balance',
    ))
        .dataOrNull!
        .id;

    final expenseCats =
        await categoryRepo.watchActiveCategories(type: CategoryType.expense).first;
    final incomeCats =
        await categoryRepo.watchActiveCategories(type: CategoryType.income).first;

    final catA = expenseCats[0].id;
    final catB = expenseCats[1].id;
    final catEmpty = expenseCats[2].id;
    final catIncome = incomeCats[0].id;

    final start = DateTime(2026, 12, 1);
    final end = DateTime(2026, 12, 31, 23, 59, 59);

    await txRepo.createTransaction(
      type: TransactionType.income,
      amount: 10000000,
      walletId: w1,
      categoryId: catIncome,
      occurredAt: DateTime(2026, 12, 2, 9),
    );
    await txRepo.createTransaction(
      type: TransactionType.expense,
      amount: 300000,
      walletId: w1,
      categoryId: catA,
      occurredAt: DateTime(2026, 12, 5, 12),
    );
    await txRepo.createTransaction(
      type: TransactionType.expense,
      amount: 700000,
      walletId: w1,
      categoryId: catB,
      occurredAt: DateTime(2026, 12, 6, 18),
    );
    await txRepo.createTransaction(
      type: TransactionType.transfer,
      amount: 2000000,
      walletId: w1,
      toWalletId: w2,
      occurredAt: DateTime(2026, 12, 7, 10),
    );

    final range = DateRangeQuery(start: start, end: end);
    final cashFlowQuery = CashFlowQuery(
      start: start,
      end: end,
      granularity: TimeGranularity.month,
    );
    final topQuery = TopExpensesQuery(start: start, end: end, limit: 1);

    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    // Giữ listener sống trong suốt test (Riverpod 3 auto-dispose nếu chỉ gọi read).
    container.listen(periodSummaryProvider(range), (_, _) {});
    container.listen(categoryExpenseTotalsProvider(range), (_, _) {});
    container.listen(categoryIncomeTotalsProvider(range), (_, _) {});
    container.listen(cashFlowBucketsProvider(cashFlowQuery), (_, _) {});
    container.listen(topExpensesProvider(topQuery), (_, _) {});
    container.listen(recentTransactionsProvider(2), (_, _) {});

    // 1. periodSummaryProvider
    final summary = await container.read(periodSummaryProvider(range).future);
    expect(summary.totalIncome, 10000000);
    expect(summary.totalExpense, 1000000);
    expect(summary.netCashFlow, 9000000);
    expect(summary.count, 4);

    // 2. categoryExpenseTotalsProvider
    final totals =
        await container.read(categoryExpenseTotalsProvider(range).future);
    expect(totals.length, 2);
    expect(totals[0].categoryId, catB);
    expect(totals[0].totalAmount, 700000);
    expect(totals[1].categoryId, catA);
    expect(totals[1].totalAmount, 300000);

    // 3. categoryExpenseTotalProvider (dùng cho 021 cảnh báo ngân sách 80%/100%)
    final catBTotal = container.read(
      categoryExpenseTotalProvider(
        CategoryDateRangeQuery(categoryId: catB, start: start, end: end),
      ),
    );
    expect(catBTotal.value, 700000);

    final catEmptyTotal = container.read(
      categoryExpenseTotalProvider(
        CategoryDateRangeQuery(categoryId: catEmpty, start: start, end: end),
      ),
    );
    expect(catEmptyTotal.value, 0);

    // 4. cashFlowBucketsProvider
    final buckets =
        await container.read(cashFlowBucketsProvider(cashFlowQuery).future);
    expect(buckets.length, 1);
    expect(buckets.first.totalIncome, 10000000);
    expect(buckets.first.totalExpense, 1000000);

    // 5. topExpensesProvider
    final top1 = await container.read(topExpensesProvider(topQuery).future);
    expect(top1.length, 1);
    expect(top1.first.amount, 700000);

    // 6. recentTransactionsProvider
    final recent2 = await container.read(recentTransactionsProvider(2).future);
    expect(recent2.length, 2);
    expect(recent2.first.isTransfer, isTrue);

    // 7. categoryIncomeTotalsProvider (bổ sung cho 020 Pie chart Thu)
    final incomeTotals =
        await container.read(categoryIncomeTotalsProvider(range).future);
    expect(incomeTotals.length, 1);
    expect(incomeTotals.first.categoryId, catIncome);
    expect(incomeTotals.first.totalAmount, 10000000);

    // 8. watchCategoryTotalsByType với transfer phải trả danh sách rỗng
    final transferTotals = await txRepo
        .watchCategoryTotalsByType(
          start: start,
          end: end,
          type: TransactionType.transfer,
        )
        .first;
    expect(transferTotals, isEmpty);
  });
}

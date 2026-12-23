import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:spendwise/features/transactions/presentation/screens/transaction_detail_screen.dart';
import 'package:spendwise/features/transactions/presentation/screens/transactions_screen.dart';
import 'package:spendwise/features/transactions/presentation/widgets/transaction_filter_sheet.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';
import 'package:spendwise/features/wallets/presentation/providers/wallet_providers.dart';

class _StubTxRepo implements TransactionRepository {
  _StubTxRepo({
    this.items = const [],
    this.shouldFail = false,
  });

  final List<TransactionModel> items;
  final bool shouldFail;

  @override
  Future<Result<TransactionPageResult>> getTransactionsPage({
    required TransactionFilter filter,
    int page = 0,
    int pageSize = TransactionConstraints.defaultPageSize,
    Map<String, String> categoryNamesById = const {},
  }) async {
    if (shouldFail) {
      return const Result.failure(
        AppException(message: 'Lỗi đọc dữ liệu mẫu', type: AppErrorType.database),
      );
    }
    return Result.success(
      TransactionPageResult(
        items: items,
        summary: TransactionSummary(
          totalIncome: items
              .where((e) => e.type == TransactionType.income)
              .fold(0, (a, b) => a + b.amount),
          totalExpense: items
              .where((e) => e.type == TransactionType.expense)
              .fold(0, (a, b) => a + b.amount),
          count: items.length,
        ),
        totalCount: items.length,
        hasMore: false,
      ),
    );
  }

  @override
  Stream<List<TransactionModel>> watchTransactions(
    TransactionFilter filter, {
    int? limit,
    Map<String, String> categoryNamesById = const {},
  }) =>
      Stream.value(items);

  @override
  Stream<TransactionModel?> watchTransactionById(String id) =>
      Stream.value(items.where((e) => e.id == id).firstOrNull);

  @override
  Future<Result<TransactionModel>> createTransaction({
    required TransactionType type,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
    TransactionSource source = TransactionSource.manual,
    String? recurringRuleId,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<TransactionModel>> updateTransaction({
    required String id,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> deleteTransaction(String id) async =>
      const Result.success(null);

  @override
  Future<LastUsedSelection?> getLastUsedSelection(TransactionType type) async =>
      null;

  @override
  Stream<TransactionSummary> watchSummary({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(TransactionSummary.zero);

  @override
  Stream<List<CategoryExpenseTotal>> watchCategoryTotalsByType({
    required DateTime start,
    required DateTime end,
    required TransactionType type,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<List<CategoryExpenseTotal>> watchExpenseTotalsByCategory({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<List<CashFlowBucket>> watchCashFlowBuckets({
    required DateTime start,
    required DateTime end,
    required TimeGranularity granularity,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<List<TransactionModel>> watchTopExpenses({
    required DateTime start,
    required DateTime end,
    int limit = 5,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<List<TransactionModel>> watchRecentTransactions({int limit = 5}) =>
      Stream.value(const []);
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN');
  });

  final now = DateTime.now();

  WalletWithBalance sampleWallet() => WalletWithBalance(
        wallet: WalletModel(
          id: 'w1',
          userId: null,
          name: 'Tiền mặt',
          type: WalletType.cash,
          initialBalance: 1000000,
          colorHex: '#0F766E',
          iconKey: 'payments',
          isArchived: false,
          sortOrder: 0,
          createdAt: now,
          updatedAt: now,
        ),
        currentBalance: 1000000,
        hasTransactions: true,
      );

  CategoryModel sampleCategory() => CategoryModel(
        id: 'c1',
        userId: null,
        name: 'Ăn uống',
        type: CategoryType.expense,
        iconKey: 'restaurant',
        colorHex: '#C2410C',
        isDefault: true,
        isArchived: false,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      );

  Widget wrap(
    Widget child, {
    required _StubTxRepo repo,
    TransactionFilter? initialFilter,
  }) {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: [
        transactionRepositoryProvider.overrideWithValue(repo),
        walletsProvider.overrideWith((_) => Stream.value([sampleWallet()])),
        archivedWalletsProvider.overrideWith((_) => Stream.value(const [])),
        categoriesProvider.overrideWith((_) => Stream.value([sampleCategory()])),
        archivedCategoriesProvider.overrideWith((_) => Stream.value(const [])),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: initialFilter == null
            ? child
            : Consumer(
                builder: (context, ref, _) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    ref.read(transactionFilterProvider.notifier).setFilter(initialFilter);
                  });
                  return child;
                },
              ),
      ),
    );
  }

  testWidgets('hiển thị trạng thái rỗng "Chưa có giao dịch" khi chưa có dữ liệu', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const TransactionsScreen(), repo: _StubTxRepo()));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có giao dịch'), findsOneWidget);
    expect(find.text('Thêm giao dịch'), findsOneWidget);
  });

  testWidgets('hiển thị trạng thái rỗng riêng "Không có kết quả phù hợp" và chip lọc', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const TransactionsScreen(),
        repo: _StubTxRepo(),
        initialFilter: const TransactionFilter(
          types: {TransactionType.expense},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Không có kết quả phù hợp'), findsOneWidget);
    expect(find.text('Chi'), findsOneWidget);
    expect(find.text('Xóa tất cả'), findsOneWidget);
  });

  testWidgets('hiển thị trạng thái lỗi thân thiện khi tải danh sách thất bại', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const TransactionsScreen(), repo: _StubTxRepo(shouldFail: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Không tải được giao dịch'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('TransactionFilterSheet chặn ngày ngược và khoảng tiền ngược', (
    tester,
  ) async {
    final badFilter = TransactionFilter(
      datePreset: DateRangePreset.custom,
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 10),
      minAmount: 500000,
      maxAmount: 100000,
    );

    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: TransactionFilterSheet(initialFilter: badFilter),
        ),
        repo: _StubTxRepo(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Áp dụng bộ lọc'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ngày bắt đầu không được lớn hơn ngày kết thúc.'),
      findsOneWidget,
    );
    expect(
      find.text('Số tiền tối thiểu không được lớn hơn số tiền tối đa.'),
      findsOneWidget,
    );
  });

  testWidgets('TransactionDetailScreen hiển thị hộp thoại xác nhận khi bấm Xóa', (
    tester,
  ) async {
    final tx = TransactionModel(
      id: 'tx1',
      type: TransactionType.expense,
      amount: 75000,
      walletId: 'w1',
      categoryId: 'c1',
      occurredAt: now,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      wrap(
        const TransactionDetailScreen(transactionId: 'tx1'),
        repo: _StubTxRepo(items: [tx]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();

    expect(find.text('Xóa giao dịch?'), findsOneWidget);
    expect(find.text('Hủy'), findsOneWidget);
  });
}

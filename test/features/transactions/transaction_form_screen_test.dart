import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/providers/category_providers.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:spendwise/features/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';
import 'package:spendwise/features/wallets/presentation/providers/wallet_providers.dart';

class _FakeTransactionRepository implements TransactionRepository {
  @override
  Future<LastUsedSelection?> getLastUsedSelection(TransactionType type) async =>
      null;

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
  Future<Result<void>> deleteTransaction(String id) =>
      throw UnimplementedError();

  @override
  Future<Result<TransactionPageResult>> getTransactionsPage({
    required TransactionFilter filter,
    int page = 0,
    int pageSize = TransactionConstraints.defaultPageSize,
    Map<String, String> categoryNamesById = const {},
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
  Stream<List<CashFlowBucket>> watchCashFlowBuckets({
    required DateTime start,
    required DateTime end,
    required TimeGranularity granularity,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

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
  Stream<List<TransactionModel>> watchRecentTransactions({int limit = 5}) =>
      Stream.value(const []);

  @override
  Stream<TransactionSummary> watchSummary({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(TransactionSummary.zero);

  @override
  Stream<List<TransactionModel>> watchTopExpenses({
    required DateTime start,
    required DateTime end,
    int limit = 5,
    Set<String> walletIds = const {},
  }) =>
      Stream.value(const []);

  @override
  Stream<TransactionModel?> watchTransactionById(String id) =>
      Stream.value(null);

  @override
  Stream<List<TransactionModel>> watchTransactions(
    TransactionFilter filter, {
    int? limit,
    Map<String, String> categoryNamesById = const {},
  }) =>
      Stream.value(const []);
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN');
  });

  final now = DateTime(2026, 12, 23, 10, 0);

  WalletWithBalance wallet({
    required String id,
    required String name,
    bool isArchived = false,
  }) {
    return WalletWithBalance(
      wallet: WalletModel(
        id: id,
        userId: null,
        name: name,
        type: WalletType.cash,
        initialBalance: 500000,
        colorHex: '#0F766E',
        iconKey: 'payments',
        isArchived: isArchived,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      ),
      currentBalance: 500000,
      hasTransactions: false,
    );
  }

  CategoryModel category({
    required String id,
    required String name,
    CategoryType type = CategoryType.expense,
  }) {
    return CategoryModel(
      id: id,
      userId: null,
      name: name,
      type: type,
      iconKey: 'restaurant',
      colorHex: '#C2410C',
      isDefault: true,
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
  }

  Widget buildApp(
    Widget child, {
    List<WalletWithBalance> activeWallets = const [],
    List<WalletWithBalance> archivedWallets = const [],
    List<CategoryModel> activeCategories = const [],
    TransactionModel? existingTx,
  }) {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: [
        transactionRepositoryProvider
            .overrideWithValue(_FakeTransactionRepository()),
        walletsProvider.overrideWith((_) => Stream.value(activeWallets)),
        archivedWalletsProvider
            .overrideWith((_) => Stream.value(archivedWallets)),
        categoriesProvider.overrideWith((_) => Stream.value(activeCategories)),
        archivedCategoriesProvider.overrideWith((_) => Stream.value(const [])),
        if (existingTx != null)
          transactionByIdProvider(existingTx.id)
              .overrideWith((_) => Stream.value(existingTx)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: child,
      ),
    );
  }

  testWidgets('chặn lưu khi số tiền rỗng hoặc bằng 0', (tester) async {
    await tester.pumpWidget(
      buildApp(
        const TransactionFormScreen(),
        activeWallets: [wallet(id: 'w1', name: 'Tiền mặt')],
        activeCategories: [category(id: 'c1', name: 'Ăn uống')],
      ),
    );
    await tester.pumpAndSettle();

    final saveBtn = find.text('Lưu giao dịch');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập số tiền lớn hơn 0.'), findsOneWidget);
  });

  testWidgets('bấm nút gợi ý +50.000 hai lần cộng dồn thành 100.000', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildApp(
        const TransactionFormScreen(),
        activeWallets: [wallet(id: 'w1', name: 'Tiền mặt')],
        activeCategories: [category(id: 'c1', name: 'Ăn uống')],
      ),
    );
    await tester.pumpAndSettle();

    final chip = find.text('+50.000');
    expect(chip, findsOneWidget);
    await tester.tap(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pump();

    expect(find.text('100.000'), findsOneWidget);
  });

  testWidgets('ẩn ví đã lưu trữ khỏi picker khi tạo mới', (tester) async {
    await tester.pumpWidget(
      buildApp(
        const TransactionFormScreen(),
        activeWallets: [wallet(id: 'w1', name: 'Ví đang dùng')],
        archivedWallets: [
          wallet(id: 'w2', name: 'Ví đã ẩn', isArchived: true),
        ],
        activeCategories: [category(id: 'c1', name: 'Ăn uống')],
      ),
    );
    await tester.pumpAndSettle();

    final walletTile = find.text('Ví đang dùng');
    await tester.ensureVisible(walletTile);
    await tester.tap(walletTile);
    await tester.pumpAndSettle();

    expect(find.text('Ví đang dùng'), findsWidgets);
    expect(find.text('Ví đã ẩn'), findsNothing);
  });

  testWidgets('khóa đổi loại giao dịch khi chỉnh sửa', (tester) async {
    final existing = TransactionModel(
      id: 'tx1',
      type: TransactionType.expense,
      amount: 50000,
      walletId: 'w1',
      categoryId: 'c1',
      occurredAt: now,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      buildApp(
        const TransactionFormScreen(transactionId: 'tx1'),
        activeWallets: [wallet(id: 'w1', name: 'Tiền mặt')],
        activeCategories: [category(id: 'c1', name: 'Ăn uống')],
        existingTx: existing,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Không thể đổi loại giao dịch khi chỉnh sửa.'),
      findsOneWidget,
    );
  });
}

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_columns.dart';
import '../tables/transactions_table.dart';

part 'transactions_dao.g.dart';

/// Kết quả tổng hợp thu/chi ở tầng SQL (đã loại trừ `transfer` và bản ghi đã xóa mềm).
class RawTransactionSummary {
  const RawTransactionSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.count,
  });

  final int totalIncome;
  final int totalExpense;
  final int count;
}

@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

  Stream<List<Transaction>> watchAll({String? walletId}) {
    final query = select(transactions)
      ..where((t) {
        final notDeleted = t.deletedAt.isNull();
        if (walletId == null) return notDeleted;
        return notDeleted &
            (t.walletId.equals(walletId) | t.toWalletId.equals(walletId));
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch();
  }

  /// Theo dõi chi tiết 1 giao dịch chưa bị xóa mềm theo [id].
  Stream<Transaction?> watchById(String id) {
    final query = select(transactions)
      ..where((t) => t.id.equals(id) & t.deletedAt.isNull());
    return query.watchSingleOrNull();
  }

  /// Lấy 1 giao dịch chưa bị xóa mềm theo [id].
  Future<Transaction?> getById(String id) {
    final query = select(transactions)
      ..where((t) => t.id.equals(id) & t.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Xây dựng biểu thức lọc SQL kết hợp AND cho bảng `transactions`.
  Expression<bool> _buildFilterExpression(
    $TransactionsTable t, {
    DateTime? startUtc,
    DateTime? endUtc,
    Set<String> types = const {},
    Set<String> walletIds = const {},
    Set<String> categoryIds = const {},
    int? minAmount,
    int? maxAmount,
  }) {
    Expression<bool> expr = t.deletedAt.isNull();

    if (startUtc != null) {
      expr = expr & t.occurredAt.isBiggerOrEqualValue(startUtc);
    }
    if (endUtc != null) {
      expr = expr & t.occurredAt.isSmallerOrEqualValue(endUtc);
    }
    if (types.isNotEmpty) {
      expr = expr & t.type.isIn(types);
    }
    if (walletIds.isNotEmpty) {
      expr = expr &
          (t.walletId.isIn(walletIds) | t.toWalletId.isIn(walletIds));
    }
    if (categoryIds.isNotEmpty) {
      // Lọc theo danh mục sẽ mặc định loại trừ chuyển khoản (category_id IS NULL).
      expr = expr & t.categoryId.isIn(categoryIds);
    }
    if (minAmount != null) {
      expr = expr & t.amount.isBiggerOrEqualValue(minAmount);
    }
    if (maxAmount != null) {
      expr = expr & t.amount.isSmallerOrEqualValue(maxAmount);
    }
    return expr;
  }

  /// Lấy 1 trang giao dịch khớp bộ lọc SQL, sắp xếp `(occurredAt DESC, id DESC)`.
  Future<List<Transaction>> getFilteredPage({
    DateTime? startUtc,
    DateTime? endUtc,
    Set<String> types = const {},
    Set<String> walletIds = const {},
    Set<String> categoryIds = const {},
    int? minAmount,
    int? maxAmount,
    int limit = 30,
    int offset = 0,
  }) {
    final query = select(transactions)
      ..where(
        (t) => _buildFilterExpression(
          t,
          startUtc: startUtc,
          endUtc: endUtc,
          types: types,
          walletIds: walletIds,
          categoryIds: categoryIds,
          minAmount: minAmount,
          maxAmount: maxAmount,
        ),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(limit, offset: offset);
    return query.get();
  }

  /// Lấy toàn bộ giao dịch khớp bộ lọc SQL (phục vụ lọc từ khóa không dấu trong Dart).
  Future<List<Transaction>> getFilteredAll({
    DateTime? startUtc,
    DateTime? endUtc,
    Set<String> types = const {},
    Set<String> walletIds = const {},
    Set<String> categoryIds = const {},
    int? minAmount,
    int? maxAmount,
  }) {
    final query = select(transactions)
      ..where(
        (t) => _buildFilterExpression(
          t,
          startUtc: startUtc,
          endUtc: endUtc,
          types: types,
          walletIds: walletIds,
          categoryIds: categoryIds,
          minAmount: minAmount,
          maxAmount: maxAmount,
        ),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.get();
  }

  /// Theo dõi danh sách giao dịch khớp bộ lọc SQL (reactive stream).
  Stream<List<Transaction>> watchFiltered({
    DateTime? startUtc,
    DateTime? endUtc,
    Set<String> types = const {},
    Set<String> walletIds = const {},
    Set<String> categoryIds = const {},
    int? minAmount,
    int? maxAmount,
    int? limit,
  }) {
    final query = select(transactions)
      ..where(
        (t) => _buildFilterExpression(
          t,
          startUtc: startUtc,
          endUtc: endUtc,
          types: types,
          walletIds: walletIds,
          categoryIds: categoryIds,
          minAmount: minAmount,
          maxAmount: maxAmount,
        ),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.watch();
  }

  /// Theo dõi giao dịch trong khoảng `[startUtc, endUtc]` (phục vụ báo cáo/dashboard).
  Stream<List<Transaction>> watchByDateRange({
    required DateTime startUtc,
    required DateTime endUtc,
    Set<String> walletIds = const {},
    Set<String> types = const {},
    int? limit,
  }) {
    return watchFiltered(
      startUtc: startUtc,
      endUtc: endUtc,
      walletIds: walletIds,
      types: types,
      limit: limit,
    );
  }

  /// Đếm tổng số giao dịch khớp bộ lọc SQL.
  Future<int> countFiltered({
    DateTime? startUtc,
    DateTime? endUtc,
    Set<String> types = const {},
    Set<String> walletIds = const {},
    Set<String> categoryIds = const {},
    int? minAmount,
    int? maxAmount,
  }) async {
    final countExp = transactions.id.count();
    final query = selectOnly(transactions)
      ..addColumns([countExp])
      ..where(
        _buildFilterExpression(
          transactions,
          startUtc: startUtc,
          endUtc: endUtc,
          types: types,
          walletIds: walletIds,
          categoryIds: categoryIds,
          minAmount: minAmount,
          maxAmount: maxAmount,
        ),
      );
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  /// Tính tổng thu, tổng chi và số giao dịch khớp bộ lọc SQL (loại trừ `transfer` khỏi thu/chi).
  Future<RawTransactionSummary> computeSummaryFiltered({
    DateTime? startUtc,
    DateTime? endUtc,
    Set<String> types = const {},
    Set<String> walletIds = const {},
    Set<String> categoryIds = const {},
    int? minAmount,
    int? maxAmount,
  }) async {
    final incomeSum = CaseWhenExpression<int>(
      cases: [
        CaseWhen(
          transactions.type.equals('income'),
          then: transactions.amount,
        ),
      ],
      orElse: const Constant(0),
    ).sum();

    final expenseSum = CaseWhenExpression<int>(
      cases: [
        CaseWhen(
          transactions.type.equals('expense'),
          then: transactions.amount,
        ),
      ],
      orElse: const Constant(0),
    ).sum();

    final countExp = transactions.id.count();

    final query = selectOnly(transactions)
      ..addColumns([incomeSum, expenseSum, countExp])
      ..where(
        _buildFilterExpression(
          transactions,
          startUtc: startUtc,
          endUtc: endUtc,
          types: types,
          walletIds: walletIds,
          categoryIds: categoryIds,
          minAmount: minAmount,
          maxAmount: maxAmount,
        ),
      );

    final row = await query.getSingle();
    return RawTransactionSummary(
      totalIncome: row.read(incomeSum) ?? 0,
      totalExpense: row.read(expenseSum) ?? 0,
      count: row.read(countExp) ?? 0,
    );
  }

  Future<int> insertTransaction(TransactionsCompanion entry) {
    return into(transactions).insert(entry);
  }

  Future<bool> updateTransaction(TransactionsCompanion entry) {
    return update(transactions).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now().toUtc();
    return (update(transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

import 'package:intl/intl.dart';

import 'transaction_filter.dart';
import 'transaction_model.dart';

/// Quy đổi [DateRangePreset] thành khoảng thời gian local `[start, end]`.
///
/// Trả về `(null, null)` khi [preset] là [DateRangePreset.all].
({DateTime? start, DateTime? end}) resolveDatePresetBounds(
  DateRangePreset preset, {
  DateTime? customStart,
  DateTime? customEnd,
  DateTime? now,
}) {
  final ref = (now ?? DateTime.now()).toLocal();
  final todayStart = DateTime(ref.year, ref.month, ref.day);
  final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59, 999);

  return switch (preset) {
    DateRangePreset.all => (start: null, end: null),
    DateRangePreset.today => (start: todayStart, end: todayEnd),
    DateRangePreset.last7Days => (
        start: todayStart.subtract(const Duration(days: 6)),
        end: todayEnd,
      ),
    DateRangePreset.thisMonth => (
        start: DateTime(ref.year, ref.month, 1),
        end: DateTime(ref.year, ref.month + 1, 0, 23, 59, 59, 999),
      ),
    DateRangePreset.lastMonth => (
        start: DateTime(ref.year, ref.month - 1, 1),
        end: DateTime(ref.year, ref.month, 0, 23, 59, 59, 999),
      ),
    DateRangePreset.custom => (
        start: customStart == null
            ? null
            : DateTime(
                customStart.toLocal().year,
                customStart.toLocal().month,
                customStart.toLocal().day,
              ),
        end: customEnd == null
            ? null
            : DateTime(
                customEnd.toLocal().year,
                customEnd.toLocal().month,
                customEnd.toLocal().day,
                23,
                59,
                59,
                999,
              ),
      ),
  };
}

/// Tính tổng thu, tổng chi và số giao dịch (loại trừ `transfer` khỏi thu/chi).
TransactionSummary computeTransactionSummary(List<TransactionModel> items) {
  var totalIncome = 0;
  var totalExpense = 0;

  for (final tx in items) {
    if (tx.type == TransactionType.income) {
      totalIncome += tx.amount;
    } else if (tx.type == TransactionType.expense) {
      totalExpense += tx.amount;
    }
  }

  return TransactionSummary(
    totalIncome: totalIncome,
    totalExpense: totalExpense,
    count: items.length,
  );
}

/// Nhóm danh sách giao dịch theo ngày địa phương (mới nhất trước).
List<TransactionDayGroup> groupTransactionsByLocalDay(
  List<TransactionModel> items,
) {
  if (items.isEmpty) return const [];

  final sorted = List<TransactionModel>.from(items)
    ..sort((a, b) {
      final dateCmp = b.occurredAt.compareTo(a.occurredAt);
      if (dateCmp != 0) return dateCmp;
      return b.id.compareTo(a.id);
    });

  final groups = <DateTime, List<TransactionModel>>{};
  for (final tx in sorted) {
    final local = tx.occurredAt.toLocal();
    final dayKey = DateTime(local.year, local.month, local.day);
    groups.putIfAbsent(dayKey, () => []).add(tx);
  }

  final result = <TransactionDayGroup>[];
  for (final entry in groups.entries) {
    final summary = computeTransactionSummary(entry.value);
    result.add(
      TransactionDayGroup(
        day: entry.key,
        totalIncome: summary.totalIncome,
        totalExpense: summary.totalExpense,
        transactions: entry.value,
      ),
    );
  }
  return result;
}

/// Tổng hợp theo từng danh mục cho [type] (`expense` hoặc `income`).
///
/// Trả về danh sách rỗng nếu [type] là [TransactionType.transfer].
/// Sắp xếp giảm dần theo `totalAmount`, sau đó tăng dần theo `categoryId`.
List<CategoryExpenseTotal> aggregateCategoryTotalsByType(
  List<TransactionModel> items, {
  required TransactionType type,
}) {
  if (type == TransactionType.transfer) return const [];

  final totals = <String, int>{};
  final counts = <String, int>{};

  for (final tx in items) {
    if (tx.isDeleted || tx.type != type) continue;
    final categoryId = tx.categoryId;
    if (categoryId == null) continue;
    totals[categoryId] = (totals[categoryId] ?? 0) + tx.amount;
    counts[categoryId] = (counts[categoryId] ?? 0) + 1;
  }

  final list = [
    for (final entry in totals.entries)
      CategoryExpenseTotal(
        categoryId: entry.key,
        totalAmount: entry.value,
        transactionCount: counts[entry.key] ?? 0,
      ),
  ];

  list.sort((a, b) {
    final amountCmp = b.totalAmount.compareTo(a.totalAmount);
    if (amountCmp != 0) return amountCmp;
    return a.categoryId.compareTo(b.categoryId);
  });
  return list;
}

/// Tổng chi theo từng danh mục (chỉ tính `expense`, giảm dần theo tổng tiền).
List<CategoryExpenseTotal> aggregateExpenseByCategory(
  List<TransactionModel> items,
) =>
    aggregateCategoryTotalsByType(items, type: TransactionType.expense);

/// Gom tổng thu / chi theo ngày, tuần hoặc tháng theo múi giờ địa phương.
List<CashFlowBucket> aggregateCashFlowBuckets(
  List<TransactionModel> items, {
  required TimeGranularity granularity,
}) {
  if (items.isEmpty) return const [];

  final buckets = <DateTime, ({int income, int expense})>{};

  for (final tx in items) {
    if (tx.isDeleted || tx.type == TransactionType.transfer) continue;
    final local = tx.occurredAt.toLocal();
    final key = switch (granularity) {
      TimeGranularity.day => DateTime(local.year, local.month, local.day),
      TimeGranularity.week => DateTime(
          local.year,
          local.month,
          local.day - (local.weekday - DateTime.monday),
        ),
      TimeGranularity.month => DateTime(local.year, local.month, 1),
    };

    final current = buckets[key] ?? (income: 0, expense: 0);
    buckets[key] = (
      income: current.income +
          (tx.type == TransactionType.income ? tx.amount : 0),
      expense: current.expense +
          (tx.type == TransactionType.expense ? tx.amount : 0),
    );
  }

  final keys = buckets.keys.toList()..sort();
  return [
    for (final key in keys)
      CashFlowBucket(
        periodStart: key,
        label: _formatBucketLabel(key, granularity),
        totalIncome: buckets[key]!.income,
        totalExpense: buckets[key]!.expense,
      ),
  ];
}

/// Lấy top N khoản chi lớn nhất (chỉ tính `expense`, giảm dần theo số tiền).
List<TransactionModel> pickTopExpenses(
  List<TransactionModel> items, {
  int limit = 5,
}) {
  if (limit <= 0) return const [];
  final expenses = items
      .where((tx) => !tx.isDeleted && tx.type == TransactionType.expense)
      .toList()
    ..sort((a, b) {
      final amountCmp = b.amount.compareTo(a.amount);
      if (amountCmp != 0) return amountCmp;
      return b.occurredAt.compareTo(a.occurredAt);
    });
  return expenses.take(limit).toList();
}

String _formatBucketLabel(DateTime date, TimeGranularity granularity) {
  return switch (granularity) {
    TimeGranularity.day => DateFormat('dd/MM', 'vi_VN').format(date),
    TimeGranularity.week => 'T${_weekOfYear(date)} (${DateFormat('dd/MM', 'vi_VN').format(date)})',
    TimeGranularity.month => DateFormat('MM/yyyy', 'vi_VN').format(date),
  };
}

int _weekOfYear(DateTime date) {
  final firstDayOfYear = DateTime(date.year, 1, 1);
  final daysOffset = firstDayOfYear.weekday - DateTime.monday;
  final firstMonday = firstDayOfYear.subtract(Duration(days: daysOffset));
  return ((date.difference(firstMonday).inDays) ~/ 7) + 1;
}

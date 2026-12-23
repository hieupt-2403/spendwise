import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spendwise/features/transactions/domain/transaction_aggregator.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';

TransactionModel _tx({
  required String id,
  required TransactionType type,
  required int amount,
  required DateTime occurredAt,
  String walletId = 'w1',
  String? toWalletId,
  String? categoryId = 'c1',
}) {
  return TransactionModel(
    id: id,
    type: type,
    amount: amount,
    walletId: walletId,
    toWalletId: toWalletId,
    categoryId: type == TransactionType.transfer ? null : categoryId,
    occurredAt: occurredAt,
    createdAt: occurredAt,
    updatedAt: occurredAt,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

  group('transaction_aggregator', () {
    test('computeTransactionSummary loại trừ transfer khỏi thu/chi', () {
      final txs = [
        _tx(
          id: '1',
          type: TransactionType.income,
          amount: 5000000,
          occurredAt: DateTime(2026, 12, 10, 8),
        ),
        _tx(
          id: '2',
          type: TransactionType.expense,
          amount: 120000,
          occurredAt: DateTime(2026, 12, 10, 12),
        ),
        _tx(
          id: '3',
          type: TransactionType.transfer,
          amount: 2000000,
          occurredAt: DateTime(2026, 12, 10, 15),
          toWalletId: 'w2',
        ),
      ];

      final summary = computeTransactionSummary(txs);
      expect(summary.totalIncome, 5000000);
      expect(summary.totalExpense, 120000);
      expect(summary.netCashFlow, 4880000);
      expect(summary.count, 3);
    });

    test('groupTransactionsByLocalDay nhóm đúng giao dịch lúc 00:05 và 23:55', () {
      final txs = [
        _tx(
          id: 'early',
          type: TransactionType.expense,
          amount: 30000,
          occurredAt: DateTime(2026, 12, 10, 0, 5),
        ),
        _tx(
          id: 'late',
          type: TransactionType.income,
          amount: 100000,
          occurredAt: DateTime(2026, 12, 10, 23, 55),
        ),
        _tx(
          id: 'prev',
          type: TransactionType.expense,
          amount: 50000,
          occurredAt: DateTime(2026, 12, 9, 23, 59),
        ),
      ];

      final groups = groupTransactionsByLocalDay(txs);
      expect(groups.length, 2);
      expect(groups.first.day, DateTime(2026, 12, 10));
      expect(groups.first.totalIncome, 100000);
      expect(groups.first.totalExpense, 30000);
      expect(groups.first.transactions.map((e) => e.id).toList(), [
        'late',
        'early',
      ]);
      expect(groups.last.day, DateTime(2026, 12, 9));
      expect(groups.last.totalExpense, 50000);
    });

    test('aggregateExpenseByCategory chỉ tính expense và sắp xếp giảm dần', () {
      final txs = [
        _tx(
          id: '1',
          type: TransactionType.expense,
          amount: 50000,
          categoryId: 'food',
          occurredAt: DateTime(2026, 12, 10),
        ),
        _tx(
          id: '2',
          type: TransactionType.expense,
          amount: 150000,
          categoryId: 'food',
          occurredAt: DateTime(2026, 12, 11),
        ),
        _tx(
          id: '3',
          type: TransactionType.expense,
          amount: 500000,
          categoryId: 'rent',
          occurredAt: DateTime(2026, 12, 12),
        ),
        _tx(
          id: '4',
          type: TransactionType.income,
          amount: 9000000,
          categoryId: 'salary',
          occurredAt: DateTime(2026, 12, 12),
        ),
      ];

      final totals = aggregateExpenseByCategory(txs);
      expect(totals.length, 2);
      expect(totals[0].categoryId, 'rent');
      expect(totals[0].totalAmount, 500000);
      expect(totals[0].transactionCount, 1);
      expect(totals[1].categoryId, 'food');
      expect(totals[1].totalAmount, 200000);
      expect(totals[1].transactionCount, 2);
    });

    test('aggregateCashFlowBuckets gom theo ngày/tuần/tháng và bỏ qua transfer', () {
      final txs = [
        _tx(
          id: '1',
          type: TransactionType.income,
          amount: 1000000,
          occurredAt: DateTime(2026, 12, 1, 9),
        ),
        _tx(
          id: '2',
          type: TransactionType.expense,
          amount: 200000,
          occurredAt: DateTime(2026, 12, 3, 18),
        ),
        _tx(
          id: '3',
          type: TransactionType.transfer,
          amount: 500000,
          toWalletId: 'w2',
          occurredAt: DateTime(2026, 12, 3, 19),
        ),
        _tx(
          id: '4',
          type: TransactionType.expense,
          amount: 300000,
          occurredAt: DateTime(2026, 11, 20, 10),
        ),
      ];

      final daily = aggregateCashFlowBuckets(
        txs,
        granularity: TimeGranularity.day,
      );
      expect(daily.length, 3);
      expect(daily.last.totalExpense, 200000);

      final monthly = aggregateCashFlowBuckets(
        txs,
        granularity: TimeGranularity.month,
      );
      expect(monthly.length, 2);
      expect(monthly[0].totalExpense, 300000);
      expect(monthly[1].totalIncome, 1000000);
      expect(monthly[1].totalExpense, 200000);
    });

    test('pickTopExpenses trả đúng top N giảm dần', () {
      final txs = [
        _tx(id: '1', type: TransactionType.expense, amount: 100, occurredAt: DateTime(2026, 12, 1)),
        _tx(id: '2', type: TransactionType.expense, amount: 500, occurredAt: DateTime(2026, 12, 2)),
        _tx(id: '3', type: TransactionType.expense, amount: 300, occurredAt: DateTime(2026, 12, 3)),
        _tx(id: '4', type: TransactionType.income, amount: 9999, occurredAt: DateTime(2026, 12, 4)),
      ];

      final top2 = pickTopExpenses(txs, limit: 2);
      expect(top2.map((e) => e.id).toList(), ['2', '3']);
    });

    test('resolveDatePresetBounds tính đúng today và thisMonth', () {
      final ref = DateTime(2026, 12, 23, 15, 30);
      final today = resolveDatePresetBounds(DateRangePreset.today, now: ref);
      expect(today.start, DateTime(2026, 12, 23, 0, 0, 0));
      expect(today.end, DateTime(2026, 12, 23, 23, 59, 59, 999));

      final thisMonth = resolveDatePresetBounds(
        DateRangePreset.thisMonth,
        now: ref,
      );
      expect(thisMonth.start, DateTime(2026, 12, 1));
      expect(thisMonth.end, DateTime(2026, 12, 31, 23, 59, 59, 999));
    });
  });
}

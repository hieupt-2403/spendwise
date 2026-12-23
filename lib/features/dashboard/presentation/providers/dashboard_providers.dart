import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../transactions/domain/transaction_filter.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../domain/dashboard_constants.dart';

/// Quản lý trạng thái ẩn / hiện số dư (`•••••• ₫`) trong phiên làm việc.
class PrivacyBalanceNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void setHidden(bool hidden) => state = hidden;
}

final privacyBalanceHiddenProvider =
    NotifierProvider<PrivacyBalanceNotifier, bool>(
  PrivacyBalanceNotifier.new,
);

/// Khoảng thời gian tháng hiện tại theo giờ địa phương.
final currentMonthDateRangeProvider = Provider<DateRangeQuery>((ref) {
  final now = DateTime.now().toLocal();
  final start = DateTime(now.year, now.month, 1);
  final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
  return DateRangeQuery(start: start, end: end);
});

/// Tổng hợp Thu / Chi / Chênh lệch tháng hiện tại (ủy quyền sang `011`).
final currentMonthSummaryProvider =
    Provider<AsyncValue<TransactionSummary>>((ref) {
  final range = ref.watch(currentMonthDateRangeProvider);
  return ref.watch(periodSummaryProvider(range));
});

/// 7 giao dịch gần đây trên Dashboard (ủy quyền sang `011`).
final dashboardRecentTransactionsProvider =
    Provider<AsyncValue<List<TransactionModel>>>((ref) {
  return ref.watch(
    recentTransactionsProvider(DashboardConstraints.recentTransactionsLimit),
  );
});

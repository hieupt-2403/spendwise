import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../transactions/domain/transaction_filter.dart';
import '../../transactions/presentation/providers/transaction_providers.dart';

/// Loại kỳ thời gian thống kê trên tab Thống kê (`020`).
enum AnalyticsPeriodType {
  week('Tuần'),
  month('Tháng'),
  year('Năm');

  const AnalyticsPeriodType(this.label);

  final String label;
}

/// Kỳ thời gian bất biến theo múi giờ địa phương (tuần bắt đầu vào Thứ 2).
class AnalyticsPeriod extends Equatable {
  const AnalyticsPeriod({
    required this.type,
    required this.anchorDate,
    required this.start,
    required this.end,
    required this.label,
  });

  final AnalyticsPeriodType type;
  final DateTime anchorDate;
  final DateTime start;
  final DateTime end;
  final String label;

  /// Tạo kỳ hiện tại theo [type].
  factory AnalyticsPeriod.current(
    AnalyticsPeriodType type, {
    DateTime? now,
  }) {
    final ref = (now ?? DateTime.now()).toLocal();
    return AnalyticsPeriod._fromDate(type, ref);
  }

  factory AnalyticsPeriod._fromDate(AnalyticsPeriodType type, DateTime ref) {
    final local = ref.toLocal();
    switch (type) {
      case AnalyticsPeriodType.week:
        final monday = DateTime(
          local.year,
          local.month,
          local.day - (local.weekday - DateTime.monday),
        );
        final sunday = DateTime(
          monday.year,
          monday.month,
          monday.day + 6,
          23,
          59,
          59,
          999,
        );
        final label =
            '${DateFormat('dd/MM', 'vi_VN').format(monday)} – ${DateFormat('dd/MM/yyyy', 'vi_VN').format(sunday)}';
        return AnalyticsPeriod(
          type: type,
          anchorDate: monday,
          start: monday,
          end: sunday,
          label: label,
        );

      case AnalyticsPeriodType.month:
        final start = DateTime(local.year, local.month, 1);
        final end = DateTime(local.year, local.month + 1, 0, 23, 59, 59, 999);
        final label = 'Tháng ${DateFormat('MM/yyyy', 'vi_VN').format(start)}';
        return AnalyticsPeriod(
          type: type,
          anchorDate: start,
          start: start,
          end: end,
          label: label,
        );

      case AnalyticsPeriodType.year:
        final start = DateTime(local.year, 1, 1);
        final end = DateTime(local.year, 12, 31, 23, 59, 59, 999);
        final label = 'Năm ${local.year}';
        return AnalyticsPeriod(
          type: type,
          anchorDate: start,
          start: start,
          end: end,
          label: label,
        );
    }
  }

  /// Lùi về kỳ trước (1 tuần / 1 tháng / 1 năm).
  AnalyticsPeriod previous() {
    return switch (type) {
      AnalyticsPeriodType.week => AnalyticsPeriod._fromDate(
          type,
          DateTime(anchorDate.year, anchorDate.month, anchorDate.day - 7),
        ),
      AnalyticsPeriodType.month => AnalyticsPeriod._fromDate(
          type,
          DateTime(anchorDate.year, anchorDate.month - 1, 1),
        ),
      AnalyticsPeriodType.year => AnalyticsPeriod._fromDate(
          type,
          DateTime(anchorDate.year - 1, 1, 1),
        ),
    };
  }

  /// Cho phép tiến tới kỳ sau hay không (chặn xem kỳ tương lai).
  bool canGoNext({DateTime? now}) {
    final currentPeriod = AnalyticsPeriod.current(type, now: now);
    return start.isBefore(currentPeriod.start);
  }

  /// Tiến sang kỳ sau; nếu đang ở kỳ hiện tại thì giữ nguyên.
  AnalyticsPeriod next({DateTime? now}) {
    if (!canGoNext(now: now)) return this;
    final candidate = switch (type) {
      AnalyticsPeriodType.week => AnalyticsPeriod._fromDate(
          type,
          DateTime(anchorDate.year, anchorDate.month, anchorDate.day + 7),
        ),
      AnalyticsPeriodType.month => AnalyticsPeriod._fromDate(
          type,
          DateTime(anchorDate.year, anchorDate.month + 1, 1),
        ),
      AnalyticsPeriodType.year => AnalyticsPeriod._fromDate(
          type,
          DateTime(anchorDate.year + 1, 1, 1),
        ),
    };
    final currentPeriod = AnalyticsPeriod.current(type, now: now);
    return candidate.start.isAfter(currentPeriod.start)
        ? currentPeriod
        : candidate;
  }

  DateRangeQuery toDateRangeQuery() => DateRangeQuery(start: start, end: end);

  /// Bar chart: Tuần→ngày, Tháng→tuần, Năm→tháng.
  CashFlowQuery toBarCashFlowQuery() => CashFlowQuery(
        start: start,
        end: end,
        granularity: switch (type) {
          AnalyticsPeriodType.week => TimeGranularity.day,
          AnalyticsPeriodType.month => TimeGranularity.week,
          AnalyticsPeriodType.year => TimeGranularity.month,
        },
      );

  /// Line chart: Tuần→ngày, Tháng→ngày, Năm→tháng.
  CashFlowQuery toLineCashFlowQuery() => CashFlowQuery(
        start: start,
        end: end,
        granularity: switch (type) {
          AnalyticsPeriodType.week => TimeGranularity.day,
          AnalyticsPeriodType.month => TimeGranularity.day,
          AnalyticsPeriodType.year => TimeGranularity.month,
        },
      );

  @override
  List<Object?> get props => [type, anchorDate, start, end, label];
}

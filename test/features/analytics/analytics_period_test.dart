import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spendwise/features/analytics/domain/analytics_period.dart';
import 'package:spendwise/features/transactions/domain/transaction_filter.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

  group('AnalyticsPeriod', () {
    test('tuần bắt đầu từ Thứ 2 và kết thúc Chủ nhật', () {
      // Thứ 4, 23/12/2026
      final ref = DateTime(2026, 12, 23, 14, 30);
      final week = AnalyticsPeriod.current(AnalyticsPeriodType.week, now: ref);

      expect(week.start, DateTime(2026, 12, 21, 0, 0, 0, 0));
      expect(week.end, DateTime(2026, 12, 27, 23, 59, 59, 999));
      expect(week.canGoNext(now: ref), isFalse);

      final prev = week.previous();
      expect(prev.start, DateTime(2026, 12, 14));
      expect(prev.end, DateTime(2026, 12, 20, 23, 59, 59, 999));
      expect(prev.canGoNext(now: ref), isTrue);

      final backToCurrent = prev.next(now: ref);
      expect(backToCurrent.start, week.start);
      // Chặn không vượt quá kỳ hiện tại
      expect(backToCurrent.next(now: ref).start, week.start);
    });

    test('tháng 2 năm nhuận (2024) có 29 ngày, năm thường (2026) có 28 ngày', () {
      final leapFeb = AnalyticsPeriod.current(
        AnalyticsPeriodType.month,
        now: DateTime(2024, 2, 15),
      );
      expect(leapFeb.start, DateTime(2024, 2, 1));
      expect(leapFeb.end.day, 29);

      final normalFeb = AnalyticsPeriod.current(
        AnalyticsPeriodType.month,
        now: DateTime(2026, 2, 10),
      );
      expect(normalFeb.start, DateTime(2026, 2, 1));
      expect(normalFeb.end.day, 28);
    });

    test('năm bao trọn 01/01 đến 31/12 và ánh xạ granularity Bar/Line đúng', () {
      final year = AnalyticsPeriod.current(
        AnalyticsPeriodType.year,
        now: DateTime(2026, 6, 1),
      );
      expect(year.start, DateTime(2026, 1, 1));
      expect(year.end, DateTime(2026, 12, 31, 23, 59, 59, 999));
      expect(year.label, 'Năm 2026');
      expect(year.toBarCashFlowQuery().granularity, TimeGranularity.month);
      expect(year.toLineCashFlowQuery().granularity, TimeGranularity.month);

      final month = AnalyticsPeriod.current(
        AnalyticsPeriodType.month,
        now: DateTime(2026, 12, 15),
      );
      expect(month.toBarCashFlowQuery().granularity, TimeGranularity.week);
      expect(month.toLineCashFlowQuery().granularity, TimeGranularity.day);
    });
  });
}

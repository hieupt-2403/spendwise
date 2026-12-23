import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter', () {
    test('định dạng số tiền VND chuẩn với dấu chấm và ký hiệu ₫', () {
      expect(CurrencyFormatter.formatVnd(1250000), '1.250.000\u00A0₫');
      expect(CurrencyFormatter.formatVnd(0), '0\u00A0₫');
      expect(CurrencyFormatter.formatVnd(-50000), '-50.000\u00A0₫');
    });

    test('hiển thị đúng tiền tố + và - theo AmountSignMode', () {
      expect(
        CurrencyFormatter.formatVnd(
          1250000,
          signMode: AmountSignMode.income,
        ),
        '+1.250.000\u00A0₫',
      );
      expect(
        CurrencyFormatter.formatVnd(
          1250000,
          signMode: AmountSignMode.expense,
        ),
        '-1.250.000\u00A0₫',
      );
      expect(
        CurrencyFormatter.formatVnd(
          0,
          signMode: AmountSignMode.income,
        ),
        '0\u00A0₫',
      );
      expect(
        CurrencyFormatter.formatVnd(
          0,
          signMode: AmountSignMode.expense,
        ),
        '0\u00A0₫',
      );
      expect(
        CurrencyFormatter.formatVnd(
          50000,
          signMode: AmountSignMode.auto,
        ),
        '+50.000\u00A0₫',
      );
      expect(
        CurrencyFormatter.formatVnd(
          -50000,
          signMode: AmountSignMode.auto,
        ),
        '-50.000\u00A0₫',
      );
    });

    test('hỗ trợ bỏ ký hiệu ₫ và ẩn số dư', () {
      expect(
        CurrencyFormatter.formatVnd(1250000, showSymbol: false),
        '1.250.000',
      );
      expect(CurrencyFormatter.formatHidden(), '••••••\u00A0₫');
    });

    test('formatInputDigits và parseVndInput xử lý đúng dữ liệu nhập', () {
      expect(CurrencyFormatter.formatInputDigits('1250000'), '1.250.000');
      expect(CurrencyFormatter.formatInputDigits('abc'), '');
      expect(CurrencyFormatter.parseVndInput('1.250.000'), 1250000);
      expect(CurrencyFormatter.parseVndInput(''), 0);
    });

    test('formatCompactVnd rút gọn chuẩn cho trục Y biểu đồ', () {
      expect(CurrencyFormatter.formatCompactVnd(0), '0');
      expect(CurrencyFormatter.formatCompactVnd(500), '500');
      expect(CurrencyFormatter.formatCompactVnd(500000), '500k');
      expect(CurrencyFormatter.formatCompactVnd(1250000), '1,3 tr');
      expect(CurrencyFormatter.formatCompactVnd(1200000), '1,2 tr');
      expect(CurrencyFormatter.formatCompactVnd(2000000), '2 tr');
      expect(CurrencyFormatter.formatCompactVnd(1500000000), '1,5 tỷ');
      expect(CurrencyFormatter.formatCompactVnd(-500000), '-500k');
    });
  });
}

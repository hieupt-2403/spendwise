import 'package:intl/intl.dart';

/// Loại dấu hiển thị cho số tiền.
enum AmountSignMode {
  /// Không thêm dấu trừ phi giá trị âm.
  none,

  /// Luôn hiển thị dấu `+` cho thu (trừ khi bằng 0) hoặc `-` cho số âm.
  income,

  /// Luôn hiển thị dấu `-` cho chi (kể cả truyền số dương > 0).
  expense,

  /// Tự động `+` nếu > 0, `-` nếu < 0, không dấu nếu == 0.
  auto,
}

/// Tiện ích định dạng tiền tệ VND theo quy chuẩn `MASTER.md` (`1.250.000\u00A0₫`).
abstract final class CurrencyFormatter {
  static final NumberFormat _vndGrouping = NumberFormat('#,##0', 'vi_VN');

  /// Định dạng số tiền sang chuẩn VND với dấu chấm phân tách hàng nghìn.
  ///
  /// Sử dụng khoảng trắng không ngắt (`\u00A0`) trước ký hiệu `₫`.
  static String formatVnd(
    num amount, {
    AmountSignMode signMode = AmountSignMode.none,
    bool showSymbol = true,
  }) {
    final rounded = amount.round();
    final absValue = rounded.abs();
    final formattedDigits = _vndGrouping.format(absValue);

    final prefix = switch (signMode) {
      AmountSignMode.none => rounded < 0 ? '-' : '',
      AmountSignMode.income => rounded > 0 ? '+' : (rounded < 0 ? '-' : ''),
      AmountSignMode.expense => rounded != 0 ? '-' : '',
      AmountSignMode.auto => rounded > 0 ? '+' : (rounded < 0 ? '-' : ''),
    };

    if (!showSymbol) {
      return '$prefix$formattedDigits';
    }
    return '$prefix$formattedDigits\u00A0₫';
  }

  /// Định dạng số tiền đã ẩn cho chế độ bảo mật.
  static String formatHidden({bool showSymbol = true}) {
    return showSymbol ? '••••••\u00A0₫' : '••••••';
  }

  /// Chuỗi số thô có dấu chấm phân cách phục vụ nhập liệu realtime.
  static String formatInputDigits(String rawDigits) {
    final digitsOnly = rawDigits.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return '';
    final parsed = int.tryParse(digitsOnly);
    if (parsed == null) return '';
    return _vndGrouping.format(parsed);
  }

  /// Chuyển chuỗi đã định dạng (`1.250.000`) về giá trị `int` (trả về `0` nếu rỗng/lỗi).
  static int parseVndInput(String formatted) {
    final digitsOnly = formatted.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return 0;
    return int.tryParse(digitsOnly) ?? 0;
  }

  /// Định dạng rút gọn có kiểm soát cho nhãn trục Y biểu đồ (`0`, `500k`, `1,2 tr`, `1,5 tỷ`).
  ///
  /// Theo `MASTER.md` mục 3.3 — KHÔNG dùng cho `TransactionTile` hoặc KPI chính.
  static String formatCompactVnd(num amount) {
    final rounded = amount.round();
    if (rounded == 0) return '0';
    final sign = rounded < 0 ? '-' : '';
    final abs = rounded.abs();

    if (abs < 1000) {
      return '$sign$abs';
    }
    if (abs < 1000000) {
      final value = abs / 1000;
      return '$sign${_formatCompactDecimal(value)}k';
    }
    if (abs < 1000000000) {
      final value = abs / 1000000;
      return '$sign${_formatCompactDecimal(value)} tr';
    }
    final value = abs / 1000000000;
    return '$sign${_formatCompactDecimal(value)} tỷ';
  }

  static String _formatCompactDecimal(double value) {
    final isWhole = (value - value.roundToDouble()).abs() < 0.05;
    if (isWhole || value >= 100) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }
}

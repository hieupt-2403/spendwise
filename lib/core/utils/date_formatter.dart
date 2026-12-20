import 'package:intl/intl.dart';

/// Tiện ích định dạng ngày giờ theo locale `vi_VN`.
abstract final class DateFormatter {
  static const String locale = 'vi_VN';

  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy', locale).format(date);
  }

  static String formatShortDate(DateTime date) {
    return DateFormat('dd/MM', locale).format(date);
  }

  static String formatMonthYear(DateTime date) {
    return DateFormat("'Tháng' MM/yyyy", locale).format(date);
  }

  static String formatTime(DateTime date) {
    return DateFormat('HH:mm', locale).format(date);
  }

  static String formatDateTime(DateTime date) {
    return DateFormat('HH:mm • dd/MM/yyyy', locale).format(date);
  }

  /// Hiển thị nhãn thân thiện cho danh sách giao dịch (Hôm nay, Hôm qua, hoặc dd/MM/yyyy).
  static String formatRelativeDay(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final targetDay = DateTime(date.year, date.month, date.day);
    final today = DateTime(reference.year, reference.month, reference.day);
    final diffDays = today.difference(targetDay).inDays;

    if (diffDays == 0) return 'Hôm nay';
    if (diffDays == 1) return 'Hôm qua';
    return formatDate(date);
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/result.dart';

// Hiếu/Dương khi cài thư viện thật chỉ thay phần implementation, giữ nguyên interface.

/// Trạng thái xử lý thông báo cục bộ.
enum NotificationActionStatus {
  scheduled('đã lên lịch'),
  cancelled('đã hủy'),
  unsupported('không hỗ trợ');

  const NotificationActionStatus(this.label);
  final String label;
}

/// Abstraction cho thông báo nhắc nhở ghi chép chi tiêu hàng ngày.
abstract interface class NotificationService {
  Future<Result<NotificationActionStatus>> scheduleDaily({
    int hour = 20,
    int minute = 0,
    String title = 'Nhắc ghi chép chi tiêu',
    String body = 'Đừng quên ghi lại các khoản chi tiêu hôm nay nhé!',
  });

  Future<Result<NotificationActionStatus>> cancelAll();
}

/// Bản Web/Stub an toàn: bỏ qua im lặng và trả về trạng thái "không hỗ trợ".
class StubNotificationService implements NotificationService {
  @override
  Future<Result<NotificationActionStatus>> scheduleDaily({
    int hour = 20,
    int minute = 0,
    String title = 'Nhắc ghi chép chi tiêu',
    String body = 'Đừng quên ghi lại các khoản chi tiêu hôm nay nhé!',
  }) async {
    return const Result.success(NotificationActionStatus.unsupported);
  }

  @override
  Future<Result<NotificationActionStatus>> cancelAll() async {
    return const Result.success(NotificationActionStatus.unsupported);
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  if (kIsWeb) {
    return StubNotificationService();
  }
  return StubNotificationService();
});

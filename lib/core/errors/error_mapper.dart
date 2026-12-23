import 'dart:async';

import 'app_exception.dart';

/// Ánh xạ lỗi kỹ thuật thành [AppException] với thông báo tiếng Việt thân thiện.
abstract final class ErrorMapper {
  static AppException map(Object error) {
    if (error is AppException) {
      return error;
    }
    if (error is TimeoutException) {
      return AppException(
        message: 'Kết nối quá thời gian chờ. Vui lòng thử lại.',
        type: AppErrorType.timeout,
        cause: error,
      );
    }
    if (error is FormatException) {
      return AppException(
        message: 'Dữ liệu trả về không đúng định dạng. Vui lòng thử lại.',
        type: AppErrorType.validation,
        cause: error,
      );
    }
    if (error is UnsupportedError) {
      return AppException(
        message: 'Tính năng này chưa được hỗ trợ trên nền tảng hiện tại.',
        type: AppErrorType.unsupportedPlatform,
        cause: error,
      );
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('network') ||
        raw.contains('failed host lookup') ||
        raw.contains('connection')) {
      return AppException(
        message: 'Không có kết nối mạng. Vui lòng kiểm tra Wi-Fi hoặc 4G.',
        type: AppErrorType.network,
        cause: error,
      );
    }
    if (raw.contains('401') ||
        raw.contains('unauthorized') ||
        raw.contains('jwt') ||
        raw.contains('invalid login')) {
      return AppException(
        message: 'Phiên đăng nhập đã hết hạn hoặc không hợp lệ.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }
    if (raw.contains('sqlite') || raw.contains('drift') || raw.contains('database')) {
      return AppException(
        message: 'Không thể lưu hoặc đọc dữ liệu cục bộ. Vui lòng thử lại.',
        type: AppErrorType.database,
        cause: error,
      );
    }
    if (raw.contains('gemini') || raw.contains('quota') || raw.contains('429')) {
      return AppException(
        message: 'Trợ lý AI đang bận. Vui lòng thử lại sau ít phút.',
        type: AppErrorType.aiService,
        cause: error,
      );
    }

    return AppException(
      message: 'Đã xảy ra sự cố ngoài ý muốn. Vui lòng thử lại.',
      type: AppErrorType.unknown,
      cause: error,
    );
  }

  /// Trả về trực tiếp thông báo tiếng Việt thân thiện cho UI.
  static String toUserMessage(Object error) => map(error).message;
}

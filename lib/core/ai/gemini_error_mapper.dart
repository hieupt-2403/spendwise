import 'dart:async';

import 'package:http/http.dart' as http;

import '../errors/app_exception.dart';

/// Phân loại lỗi retryable và ánh xạ lỗi Gemini REST API sang thông báo tiếng Việt thân thiện.
abstract final class GeminiErrorMapper {
  /// Chỉ thử lại với `408` (Request Timeout), `429` (Rate Limit) và lỗi máy chủ `5xx`.
  static bool isRetryableStatusCode(int statusCode) {
    return statusCode == 408 ||
        statusCode == 429 ||
        (statusCode >= 500 && statusCode <= 599);
  }

  /// Chỉ thử lại với lỗi timeout hoặc kết nối mạng tạm thời.
  static bool isRetryableError(Object error) {
    if (error is TimeoutException) {
      return true;
    }
    if (error is AppException) {
      return error.type == AppErrorType.timeout ||
          error.type == AppErrorType.network;
    }
    if (error is http.ClientException) {
      return true;
    }
    return _looksLikeTransientNetwork(error.toString());
  }

  /// Ánh xạ HTTP status code từ Gemini sang [AppException] an toàn (không lộ raw body/key).
  static AppException fromHttpResponse(int statusCode, String body) {
    final safeCause = 'HTTP $statusCode';
    return switch (statusCode) {
      400 => AppException(
          message:
              'Yêu cầu gửi tới trợ lý AI không hợp lệ. Vui lòng kiểm tra lại dữ liệu đầu vào.',
          type: AppErrorType.validation,
          cause: safeCause,
        ),
      401 || 403 => AppException(
          message:
              'Khóa Gemini AI không hợp lệ hoặc chưa được cấp quyền. Vui lòng kiểm tra cấu hình hoặc nhập thủ công.',
          type: AppErrorType.unauthorized,
          cause: safeCause,
        ),
      404 => AppException(
          message:
              'Không tìm thấy mô hình Gemini AI được cấu hình. Vui lòng thử lại sau.',
          type: AppErrorType.aiService,
          cause: safeCause,
        ),
      408 => AppException(
          message: 'Kết nối tới trợ lý AI quá thời gian chờ. Vui lòng thử lại.',
          type: AppErrorType.timeout,
          cause: safeCause,
        ),
      413 => AppException(
          message:
              'Nội dung gửi lên vượt quá dung lượng cho phép. Vui lòng rút gọn và thử lại.',
          type: AppErrorType.validation,
          cause: safeCause,
        ),
      429 => AppException(
          message:
              'Trợ lý AI đang bận hoặc vượt giới hạn lượt gọi tạm thời. Vui lòng thử lại sau ít phút.',
          type: AppErrorType.aiService,
          cause: safeCause,
        ),
      >= 500 && <= 599 => AppException(
          message:
              'Dịch vụ Gemini AI đang gặp sự cố tạm thời. Vui lòng thử lại sau.',
          type: AppErrorType.aiService,
          cause: safeCause,
        ),
      _ => AppException(
          message: 'Không thể kết nối tới trợ lý AI. Vui lòng thử lại.',
          type: AppErrorType.aiService,
          cause: safeCause,
        ),
    };
  }

  /// Ánh xạ ngoại lệ Dart/HTTP sang [AppException] tiếng Việt thân thiện.
  static AppException fromException(Object error) {
    if (error is AppException) {
      return error;
    }
    if (error is TimeoutException) {
      return AppException(
        message:
            'Phân tích AI quá thời gian chờ. Vui lòng kiểm tra kết nối mạng và thử lại.',
        type: AppErrorType.timeout,
        cause: error,
      );
    }
    if (error is FormatException) {
      return AppException(
        message:
            'Phản hồi từ trợ lý AI không đúng định dạng mong muốn. Vui lòng thử lại.',
        type: AppErrorType.aiService,
        cause: error,
      );
    }
    if (error is http.ClientException ||
        _looksLikeTransientNetwork(error.toString())) {
      return AppException(
        message:
            'Không thể kết nối mạng tới dịch vụ AI. Vui lòng kiểm tra Wi-Fi/4G hoặc nhập thủ công.',
        type: AppErrorType.network,
        cause: error,
      );
    }
    return AppException(
      message: 'Đã xảy ra sự cố khi xử lý với trợ lý AI. Vui lòng thử lại.',
      type: AppErrorType.aiService,
      cause: error,
    );
  }

  static bool _looksLikeTransientNetwork(String raw) {
    final lower = raw.toLowerCase();
    return lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection closed') ||
        lower.contains('connection reset') ||
        lower.contains('connection refused') ||
        lower.contains('xmlhttprequest') ||
        lower.contains('network is unreachable') ||
        lower.contains('timed out') ||
        lower.contains('timeout');
  }
}

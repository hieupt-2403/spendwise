import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';

/// Ánh xạ lỗi xác thực/đồng bộ sang [AppException] với thông báo tiếng Việt thân thiện.
/// Tuyệt đối không trả về raw exception hoặc stack trace ra giao diện.
abstract final class AuthErrorMapper {
  static AppException map(Object error) {
    if (error is AppException) {
      return error;
    }

    if (error is TimeoutException) {
      return AppException(
        message:
            'Kết nối tới máy chủ quá thời gian chờ. Vui lòng kiểm tra mạng và thử lại.',
        type: AppErrorType.timeout,
        cause: error,
      );
    }

    if (error is AuthException) {
      return _mapAuthException(error);
    }

    if (error is PostgrestException) {
      return _mapPostgrestException(error);
    }

    final raw = error.toString().toLowerCase();
    final typeName = error.runtimeType.toString().toLowerCase();

    if (typeName.contains('socketexception') ||
        raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('connection refused') ||
        raw.contains('connection reset') ||
        raw.contains('clientexception') ||
        raw.contains('xmlhttprequest') ||
        raw.contains('network is unreachable')) {
      return AppException(
        message:
            'Không có kết nối mạng. Dữ liệu cục bộ vẫn được lưu an toàn và sẽ tự đồng bộ khi có mạng.',
        type: AppErrorType.network,
        cause: error,
      );
    }

    return ErrorMapper.map(error);
  }

  /// Ánh xạ mã lỗi callback từ deep link / URL (ví dụ `otp_expired`, `access_denied`).
  static AppException mapCallbackError({
    String? errorCode,
    String? errorDescription,
  }) {
    final code = (errorCode ?? '').trim().toLowerCase();
    final desc = (errorDescription ?? '').trim().toLowerCase();

    if (code == 'otp_expired' ||
        desc.contains('expired') ||
        desc.contains('invalid') ||
        desc.contains('otp')) {
      return const AppException(
        message:
            'Liên kết xác minh hoặc đặt lại mật khẩu đã hết hạn hoặc không còn hợp lệ. Vui lòng yêu cầu gửi lại email mới.',
        type: AppErrorType.unauthorized,
      );
    }

    if (code == 'access_denied' || desc.contains('access_denied')) {
      return const AppException(
        message: 'Bạn đã hủy quá trình xác thực hoặc từ chối cấp quyền.',
        type: AppErrorType.unauthorized,
      );
    }

    return const AppException(
      message: 'Liên kết xác thực không hợp lệ hoặc đã hết hạn. Vui lòng thử lại.',
      type: AppErrorType.unauthorized,
    );
  }

  static AppException _mapAuthException(AuthException error) {
    final code = (error.code ?? '').trim().toLowerCase();
    final msg = error.message.trim().toLowerCase();
    final status = int.tryParse(error.statusCode ?? '');

    if (code == 'invalid_credentials' ||
        msg.contains('invalid login credentials') ||
        msg.contains('invalid email or password')) {
      return AppException(
        message: 'Email hoặc mật khẩu không chính xác. Vui lòng kiểm tra lại.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }

    if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
      return AppException(
        message:
            'Email của bạn chưa được xác minh. Vui lòng kiểm tra hộp thư hoặc yêu cầu gửi lại email xác nhận.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }

    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        msg.contains('already registered') ||
        msg.contains('already exists')) {
      return AppException(
        message:
            'Email này đã được đăng ký. Vui lòng chuyển sang Đăng nhập hoặc dùng Quên mật khẩu.',
        type: AppErrorType.validation,
        cause: error,
      );
    }

    if (code == 'weak_password' ||
        msg.contains('password should be at least')) {
      return AppException(
        message: 'Mật khẩu chưa đủ mạnh. Vui lòng dùng ít nhất 8 ký tự.',
        type: AppErrorType.validation,
        cause: error,
      );
    }

    if (code == 'same_password' ||
        msg.contains('different from the old password')) {
      return AppException(
        message: 'Mật khẩu mới cần khác với mật khẩu hiện tại.',
        type: AppErrorType.validation,
        cause: error,
      );
    }

    if (code == 'otp_expired' ||
        msg.contains('token has expired') ||
        msg.contains('otp_expired')) {
      return AppException(
        message:
            'Liên kết xác minh hoặc đặt lại mật khẩu đã hết hạn. Vui lòng yêu cầu gửi lại email mới.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }

    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        status == 429 ||
        msg.contains('rate limit') ||
        msg.contains('too many requests')) {
      return AppException(
        message:
            'Bạn thao tác quá nhanh. Vui lòng đợi khoảng 1 phút rồi thử lại.',
        type: AppErrorType.validation,
        cause: error,
      );
    }

    if (code == 'signup_disabled') {
      return AppException(
        message: 'Tính năng đăng ký hiện đang tạm khóa.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }

    if (msg.contains('cancel') || msg.contains('access_denied')) {
      return AppException(
        message: 'Bạn đã hủy đăng nhập.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }

    if (msg.contains('socketexception') ||
        msg.contains('network') ||
        msg.contains('failed host lookup') ||
        msg.contains('connection')) {
      return AppException(
        message:
            'Không thể kết nối máy chủ xác thực. Vui lòng kiểm tra kết nối mạng.',
        type: AppErrorType.network,
        cause: error,
      );
    }

    if (status != null && status >= 500) {
      return AppException(
        message:
            'Dịch vụ xác thực đang tạm thời gián đoạn. Vui lòng thử lại sau ít phút.',
        type: AppErrorType.network,
        cause: error,
      );
    }

    return AppException(
      message: 'Không thể hoàn tất xác thực. Vui lòng kiểm tra thông tin và thử lại.',
      type: AppErrorType.unauthorized,
      cause: error,
    );
  }

  static AppException _mapPostgrestException(PostgrestException error) {
    final code = (error.code ?? '').trim().toUpperCase();
    final msg = error.message.toLowerCase();

    if (code == '42501' || msg.contains('row-level security')) {
      return AppException(
        message:
            'Phiên đăng nhập không có quyền đồng bộ dữ liệu này. Vui lòng đăng nhập lại.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }

    if (code == '23503' || code == '23505' || code == '23514' || code.startsWith('22')) {
      return AppException(
        message:
            'Một số bản ghi đồng bộ không hợp lệ đã được đánh dấu xung đột an toàn để tránh sai lệch dữ liệu.',
        type: AppErrorType.database,
        cause: error,
      );
    }

    if (code == 'PGRST301' || msg.contains('jwt')) {
      return AppException(
        message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        type: AppErrorType.unauthorized,
        cause: error,
      );
    }

    return AppException(
      message: 'Không thể đồng bộ dữ liệu với đám mây lúc này. Vui lòng thử lại.',
      type: AppErrorType.network,
      cause: error,
    );
  }
}

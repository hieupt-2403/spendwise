import 'package:equatable/equatable.dart';

/// Phân loại lỗi chuẩn hóa trong toàn ứng dụng SpendWise.
enum AppErrorType {
  network,
  timeout,
  unauthorized,
  validation,
  database,
  aiService,
  unsupportedPlatform,
  unknown,
}

/// Lớp ngoại lệ chuẩn của ứng dụng, tách biệt thông điệp người dùng và lỗi gốc.
class AppException extends Equatable implements Exception {
  const AppException({
    required this.message,
    this.type = AppErrorType.unknown,
    this.cause,
  });

  /// Thông báo tiếng Việt thân thiện hiển thị cho người dùng.
  final String message;
  final AppErrorType type;
  final Object? cause;

  @override
  List<Object?> get props => [message, type, cause];

  @override
  String toString() => 'AppException(type: $type, message: $message)';
}

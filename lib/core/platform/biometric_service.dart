import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_exception.dart';
import '../errors/result.dart';

// Hiếu/Dương khi cài thư viện thật chỉ thay phần implementation, giữ nguyên interface.

/// Abstraction cho xác thực sinh trắc học (vân tay / Face ID).
abstract interface class BiometricService {
  Future<bool> isAvailable();

  Future<Result<bool>> authenticate({
    String reason = 'Xác thực để mở khóa SpendWise',
  });
}

/// Bản Web/Stub an toàn: báo không khả dụng và không văng lỗi.
class StubBiometricService implements BiometricService {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<Result<bool>> authenticate({
    String reason = 'Xác thực để mở khóa SpendWise',
  }) async {
    return const Result.failure(
      AppException(
        message: 'Thiết bị hoặc trình duyệt hiện tại không hỗ trợ sinh trắc học.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }
}

final biometricServiceProvider = Provider<BiometricService>((ref) {
  if (kIsWeb) {
    return StubBiometricService();
  }
  return StubBiometricService();
});

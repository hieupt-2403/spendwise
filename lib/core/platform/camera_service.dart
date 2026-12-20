import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_exception.dart';
import '../errors/result.dart';

// Hiếu/Dương khi cài thư viện thật chỉ thay phần implementation, giữ nguyên interface.

/// Dữ liệu ảnh hóa đơn trả về từ [CameraService].
class PickedReceiptImage {
  const PickedReceiptImage({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;
}

/// Abstraction cho tính năng chụp/chọn ảnh hóa đơn.
abstract interface class CameraService {
  Future<Result<PickedReceiptImage>> pickReceiptImage();
}

/// Bản fallback an toàn cho Web (trình duyệt không mở camera trực tiếp như native).
class WebCameraService implements CameraService {
  @override
  Future<Result<PickedReceiptImage>> pickReceiptImage() async {
    return const Result.failure(
      AppException(
        message: 'Không hỗ trợ camera, hãy chọn ảnh từ máy.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }
}

/// Bản Stub tạm thời trên mobile trước khi tích hợp package camera / image_picker thật.
class StubCameraService implements CameraService {
  @override
  Future<Result<PickedReceiptImage>> pickReceiptImage() async {
    return const Result.failure(
      AppException(
        message: 'Tính năng chụp hóa đơn chưa được cài đặt.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }
}

final cameraServiceProvider = Provider<CameraService>((ref) {
  if (kIsWeb) {
    return WebCameraService();
  }
  return StubCameraService();
});

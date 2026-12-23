import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_exception.dart';
import '../errors/result.dart';
import 'camera_service_impl.dart';

// Hiếu/Dương khi cài thư viện thật chỉ thay phần implementation, giữ nguyên interface.

/// Nguồn chọn ảnh hóa đơn.
enum ReceiptImageSource {
  camera,
  gallery,
}

/// Dữ liệu ảnh hóa đơn trả về từ [CameraService].
class PickedReceiptImage {
  const PickedReceiptImage({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;
}

/// Abstraction cho tính năng chụp/chọn và lưu trữ ảnh hóa đơn.
abstract interface class CameraService {
  /// Giữ tương thích ngược chữ ký cũ.
  Future<Result<PickedReceiptImage>> pickReceiptImage();

  /// Chọn hoặc chụp ảnh hóa đơn (nén `maxWidth/maxHeight = 1280`, `imageQuality = 80`).
  Future<Result<PickedReceiptImage>> pickImage({
    ReceiptImageSource source = ReceiptImageSource.gallery,
  });

  /// Lưu ảnh hóa đơn: Mobile -> file qua `path_provider`; Web -> data URI (`<= 1.5 MB`).
  Future<Result<String>> saveReceiptImage(PickedReceiptImage image);

  /// Xóa file ảnh cục bộ khi thay ảnh mới hoặc gỡ ảnh (bọc `try/catch`, bỏ qua an toàn nếu không tồn tại hoặc là data URI).
  /// Lưu ý: khi soft delete giao dịch, GIỮ NGUYÊN file ảnh để tránh mất dữ liệu khi đồng bộ/khôi phục ở module `001`.
  Future<void> deleteReceiptImage(String? pathOrDataUri);
}

/// Bản fallback an toàn cho Web (giữ nguyên để tương thích các test cũ).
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

  @override
  Future<Result<PickedReceiptImage>> pickImage({
    ReceiptImageSource source = ReceiptImageSource.gallery,
  }) =>
      pickReceiptImage();

  @override
  Future<Result<String>> saveReceiptImage(PickedReceiptImage image) async {
    return const Result.failure(
      AppException(
        message: 'Không hỗ trợ lưu ảnh trên Web với bản fallback.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }

  @override
  Future<void> deleteReceiptImage(String? pathOrDataUri) async {}
}

/// Bản Stub tạm thời (giữ nguyên để tương thích các test cũ).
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

  @override
  Future<Result<PickedReceiptImage>> pickImage({
    ReceiptImageSource source = ReceiptImageSource.gallery,
  }) =>
      pickReceiptImage();

  @override
  Future<Result<String>> saveReceiptImage(PickedReceiptImage image) async {
    return const Result.failure(
      AppException(
        message: 'Tính năng lưu hóa đơn chưa được cài đặt.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }

  @override
  Future<void> deleteReceiptImage(String? pathOrDataUri) async {}
}

final cameraServiceProvider = Provider<CameraService>((ref) {
  return CameraServiceImpl();
});

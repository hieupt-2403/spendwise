import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../errors/app_exception.dart';
import '../errors/result.dart';
import 'camera_service.dart';
import 'camera_storage_io.dart'
    if (dart.library.html) 'camera_storage_web.dart' as storage;

/// Triển khai thật [CameraService] bằng `image_picker` và conditional storage (`IO` / `Web`).
class CameraServiceImpl implements CameraService {
  CameraServiceImpl({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const double maxDimension = 1280;
  static const int compressionQuality = 80;
  static const int maxWebAttachmentBytes = 1500000;

  @override
  Future<Result<PickedReceiptImage>> pickReceiptImage() {
    return pickImage(source: ReceiptImageSource.gallery);
  }

  @override
  Future<Result<PickedReceiptImage>> pickImage({
    ReceiptImageSource source = ReceiptImageSource.gallery,
  }) async {
    try {
      // Trên Web fallback sang thư viện ảnh / file picker an toàn.
      final effectiveSource = (kIsWeb || source == ReceiptImageSource.gallery)
          ? ImageSource.gallery
          : ImageSource.camera;

      final file = await _picker.pickImage(
        source: effectiveSource,
        maxWidth: maxDimension,
        maxHeight: maxDimension,
        imageQuality: compressionQuality,
      );

      if (file == null) {
        return const Result.failure(
          AppException(
            message: 'Đã hủy chọn ảnh.',
            type: AppErrorType.validation,
          ),
        );
      }

      final bytes = await file.readAsBytes();
      return Result.success(
        PickedReceiptImage(
          bytes: bytes,
          fileName: file.name,
        ),
      );
    } on PlatformException catch (e) {
      final code = e.code.toLowerCase();
      if (code.contains('denied') || code.contains('permission')) {
        return const Result.failure(
          AppException(
            message:
                'Ứng dụng chưa được cấp quyền truy cập camera/ảnh. Vui lòng cấp quyền trong Cài đặt.',
            type: AppErrorType.unauthorized,
          ),
        );
      }
      if (code.contains('camera') || code.contains('unavailable')) {
        return const Result.failure(
          AppException(
            message:
                'Thiết bị không khả dụng camera. Hãy chọn ảnh từ máy.',
            type: AppErrorType.unsupportedPlatform,
          ),
        );
      }
      return Result.failure(
        AppException(
          message: 'Không thể chọn ảnh hóa đơn. Vui lòng thử lại.',
          type: AppErrorType.unknown,
          cause: e,
        ),
      );
    } on MissingPluginException {
      return const Result.failure(
        AppException(
          message: 'Không hỗ trợ camera trên nền tảng này. Hãy chọn ảnh từ máy.',
          type: AppErrorType.unsupportedPlatform,
        ),
      );
    } catch (e) {
      return Result.failure(
        AppException(
          message: 'Không thể đọc ảnh hóa đơn. Vui lòng thử lại.',
          type: AppErrorType.unknown,
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<String>> saveReceiptImage(PickedReceiptImage image) {
    return storage.saveReceiptImageBytes(
      image.bytes,
      fileName: image.fileName,
      maxWebBytes: maxWebAttachmentBytes,
    );
  }

  @override
  Future<void> deleteReceiptImage(String? pathOrDataUri) {
    return storage.deleteReceiptImageStored(pathOrDataUri);
  }
}

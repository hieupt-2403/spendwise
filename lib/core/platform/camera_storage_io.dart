import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../errors/app_exception.dart';
import '../errors/result.dart';
import '../utils/uuid_generator.dart';

/// Lưu ảnh hóa đơn vào thư mục cục bộ ứng dụng (`receipts/<uuid>.jpg`).
Future<Result<String>> saveReceiptImageBytes(
  Uint8List bytes, {
  String? fileName,
  int maxWebBytes = 1500000,
}) async {
  try {
    final docsDir = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory('${docsDir.path}${Platform.pathSeparator}receipts');
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }

    final ext = _extractExtension(fileName);
    final targetPath =
        '${receiptsDir.path}${Platform.pathSeparator}${UuidGenerator.v4()}.$ext';
    final file = File(targetPath);
    await file.writeAsBytes(bytes, flush: true);
    return Result.success(file.path);
  } catch (e) {
    return Result.failure(
      AppException(
        message: 'Không thể lưu ảnh hóa đơn trên thiết bị.',
        type: AppErrorType.database,
        cause: e,
      ),
    );
  }
}

/// Xóa file ảnh hóa đơn cục bộ (an toàn, không ném lỗi nếu file không tồn tại).
Future<void> deleteReceiptImageStored(String? pathOrDataUri) async {
  if (pathOrDataUri == null ||
      pathOrDataUri.trim().isEmpty ||
      pathOrDataUri.startsWith('data:')) {
    return;
  }
  try {
    final file = File(pathOrDataUri);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {
    // Bỏ qua lỗi dọn file để không làm hỏng thao tác lưu giao dịch.
  }
}

String _extractExtension(String? fileName) {
  if (fileName == null || !fileName.contains('.')) return 'jpg';
  final ext = fileName.split('.').last.toLowerCase();
  if (ext == 'png' || ext == 'webp' || ext == 'jpeg' || ext == 'jpg') {
    return ext;
  }
  return 'jpg';
}

import 'dart:convert';
import 'dart:typed_data';

import '../errors/app_exception.dart';
import '../errors/result.dart';

/// Lưu ảnh hóa đơn trên Web dưới dạng data URI (`<= 1.5 MB`).
Future<Result<String>> saveReceiptImageBytes(
  Uint8List bytes, {
  String? fileName,
  int maxWebBytes = 1500000,
}) async {
  if (bytes.length > maxWebBytes) {
    return const Result.failure(
      AppException(
        message: 'Ảnh quá lớn khi lưu trên Web (tối đa 1,5 MB). Vui lòng chọn ảnh nhỏ hơn.',
        type: AppErrorType.validation,
      ),
    );
  }

  final mime = _detectMimeType(fileName);
  final encoded = base64Encode(bytes);
  return Result.success('data:$mime;base64,$encoded');
}

/// Không có hệ thống file cục bộ trên Web nên bỏ qua an toàn.
Future<void> deleteReceiptImageStored(String? pathOrDataUri) async {}

String _detectMimeType(String? fileName) {
  if (fileName == null) return 'image/jpeg';
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

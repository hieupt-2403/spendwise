import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_exception.dart';
import '../errors/result.dart';

// Hiếu/Dương khi cài thư viện thật chỉ thay phần implementation, giữ nguyên interface.

/// Abstraction cho tính năng xuất báo cáo / dữ liệu ra tệp (CSV / PDF / JSON).
abstract interface class FileExportService {
  Future<Result<String>> saveFile(Uint8List bytes, String name);
}

/// Bản Web fallback: khi triển khai thật sẽ dùng cơ chế tải file trên trình duyệt (Blob / Anchor download).
class WebFileExportService implements FileExportService {
  @override
  Future<Result<String>> saveFile(Uint8List bytes, String name) async {
    // Ghi chú: Sẽ dùng cơ chế tải file trên trình duyệt ở sprint xuất báo cáo.
    return const Result.failure(
      AppException(
        message: 'Tính năng xuất tệp trên trình duyệt chưa cài đặt.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }
}

/// Bản Stub trên mobile trước khi cài thư viện lưu tệp thật.
class StubFileExportService implements FileExportService {
  @override
  Future<Result<String>> saveFile(Uint8List bytes, String name) async {
    return const Result.failure(
      AppException(
        message: 'Tính năng xuất tệp chưa cài đặt.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }
}

final fileExportServiceProvider = Provider<FileExportService>((ref) {
  if (kIsWeb) {
    return WebFileExportService();
  }
  return StubFileExportService();
});

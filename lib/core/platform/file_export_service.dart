import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_exception.dart';
import '../errors/result.dart';
import 'file_export_io.dart'
    if (dart.library.js_interop) 'file_export_web.dart' as platform_export;

/// Abstraction cho tính năng xuất báo cáo / dữ liệu ra tệp (HTML / CSV / PDF / JSON).
abstract interface class FileExportService {
  Future<Result<String>> saveFile(Uint8List bytes, String name);
}

/// Triển khai đa nền tảng an toàn:
/// - Android / Desktop: lưu file qua `path_provider`.
/// - Web: tải file thật trực tiếp qua Blob & `<a download>` (tương thích JS/Wasm).
class PlatformFileExportService implements FileExportService {
  @override
  Future<Result<String>> saveFile(Uint8List bytes, String name) {
    return platform_export.saveExportFilePlatform(bytes, name);
  }
}

/// Giữ tương thích ngược cho unit test cũ.
class WebFileExportService implements FileExportService {
  @override
  Future<Result<String>> saveFile(Uint8List bytes, String name) async {
    return const Result.failure(
      AppException(
        message: 'Tính năng xuất tệp trên trình duyệt chưa cài đặt.',
        type: AppErrorType.unsupportedPlatform,
      ),
    );
  }
}

/// Giữ tương thích ngược cho unit test cũ.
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
  return PlatformFileExportService();
});

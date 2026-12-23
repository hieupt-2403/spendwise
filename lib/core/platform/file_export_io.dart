import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../errors/error_mapper.dart';
import '../errors/result.dart';

/// Lưu file xuất báo cáo trên Android / Desktop vào thư mục tài liệu ứng dụng.
Future<Result<String>> saveExportFilePlatform(
  Uint8List bytes,
  String fileName,
) async {
  try {
    final baseDir = await getApplicationDocumentsDirectory();
    final exportsDir = Directory('${baseDir.path}/exports');
    if (!await exportsDir.exists()) {
      await exportsDir.create(recursive: true);
    }
    final file = File('${exportsDir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return Result.success(file.path);
  } catch (e) {
    return Result.failure(ErrorMapper.map(e));
  }
}

import 'dart:js_interop';
import 'dart:typed_data';

import '../errors/error_mapper.dart';
import '../errors/result.dart';

@JS('Blob')
extension type _JsBlob._(JSObject _) implements JSObject {
  external factory _JsBlob(JSArray<JSAny> parts, _BlobPropertyBag options);
}

@JS()
@anonymous
extension type _BlobPropertyBag._(JSObject _) implements JSObject {
  external factory _BlobPropertyBag({String type});
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_JsBlob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

@JS('document.createElement')
external _HtmlAnchorElement _createAnchor(String tag);

extension type _HtmlAnchorElement._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
}

/// Tải file trực tiếp trên trình duyệt (tương thích cả JS lẫn Wasm, không cần thêm package).
Future<Result<String>> saveExportFilePlatform(
  Uint8List bytes,
  String fileName,
) async {
  try {
    final mimeType = _mimeTypeFor(fileName);
    final blob = _JsBlob(
      <JSAny>[bytes.toJS].toJS,
      _BlobPropertyBag(type: mimeType),
    );
    final url = _createObjectUrl(blob);
    final anchor = _createAnchor('a')
      ..href = url
      ..download = fileName;
    anchor.click();
    _revokeObjectUrl(url);
    return Result.success('download:$fileName');
  } catch (e) {
    return Result.failure(ErrorMapper.map(e));
  }
}

String _mimeTypeFor(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.html') || lower.endsWith('.htm')) {
    return 'text/html;charset=utf-8';
  }
  if (lower.endsWith('.csv')) {
    return 'text/csv;charset=utf-8';
  }
  if (lower.endsWith('.json')) {
    return 'application/json;charset=utf-8';
  }
  return 'application/octet-stream';
}

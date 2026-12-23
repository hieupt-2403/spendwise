/// Hằng số cấu hình mặc định cho Gemini REST API.
abstract final class GeminiConfig {
  static const String baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';
  static const String defaultModel = 'gemini-3.5-flash-lite';
  static const Duration defaultTimeout = Duration(seconds: 25);
  static const int defaultMaxRetries = 2;
  static const Duration defaultInitialRetryDelay = Duration(seconds: 1);

  /// Giới hạn kích thước ảnh inline Base64 gửi trực tiếp qua REST API (4 MB).
  static const int maxInlineImageBytes = 4 * 1024 * 1024;

  static Uri generateContentUri(String model) {
    var trimmed = model.trim();
    if (trimmed.startsWith('models/')) {
      trimmed = trimmed.substring('models/'.length).trim();
    }
    final normalized = trimmed.isEmpty ? defaultModel : trimmed;
    return Uri.parse('$baseUrl/models/$normalized:generateContent');
  }
}

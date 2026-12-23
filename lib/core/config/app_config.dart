/// Cấu hình môi trường nạp qua `--dart-define` (KHÔNG hardcode key thật trong mã nguồn).
abstract final class AppConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  static bool get isGeminiConfigured => geminiApiKey.trim().isNotEmpty;

  /// `true` khi cả Supabase và Gemini API đều đã được nạp cấu hình hợp lệ.
  static bool get isConfigured => isSupabaseConfigured && isGeminiConfigured;
}

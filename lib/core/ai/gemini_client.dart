import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../errors/app_exception.dart';
import '../errors/result.dart';
import 'gemini_config.dart';
import 'gemini_error_mapper.dart';
import 'gemini_models.dart';

/// Abstraction giao tiếp với Gemini REST API, dùng chung cho các tính năng AI (trọng tâm `003-ai-nlp-assistant`).
abstract interface class GeminiClient {
  bool get isConfigured;

  Future<Result<GeminiGenerateResponse>> generateContent(
    GeminiGenerateRequest request, {
    Duration? timeout,
  });

  Future<Result<GeminiGenerateResponse>> generateJson({
    required List<GeminiContent> contents,
    GeminiContent? systemInstruction,
    Map<String, dynamic>? responseSchema,
    String? model,
    double temperature = 0.1,
    int maxOutputTokens = 2048,
    Duration? timeout,
  });

  Future<Result<GeminiGenerateResponse>> generateText({
    required List<GeminiContent> contents,
    GeminiContent? systemInstruction,
    String? model,
    double temperature = 0.4,
    int maxOutputTokens = 2048,
    Duration? timeout,
  });
}

/// Triển khai [GeminiClient] gọi trực tiếp Gemini REST API qua package `http`.
class HttpGeminiClient implements GeminiClient {
  HttpGeminiClient({
    http.Client? httpClient,
    String? apiKey,
    String? defaultModel,
    this.defaultTimeout = GeminiConfig.defaultTimeout,
    int maxRetries = GeminiConfig.defaultMaxRetries,
    this.initialRetryDelay = GeminiConfig.defaultInitialRetryDelay,
    this.sleep,
  })  : _ownsHttpClient = httpClient == null,
        _httpClient = httpClient ?? http.Client(),
        _apiKey = (apiKey ?? AppConfig.geminiApiKey).trim(),
        _defaultModel = _resolveModel(defaultModel ?? AppConfig.geminiModel),
        _maxRetries = maxRetries < 0 ? 0 : maxRetries;

  final bool _ownsHttpClient;
  final http.Client _httpClient;
  final String _apiKey;
  final String _defaultModel;
  final Duration defaultTimeout;
  final int _maxRetries;
  final Duration initialRetryDelay;
  final Future<void> Function(Duration delay)? sleep;

  static String _resolveModel(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? GeminiConfig.defaultModel : trimmed;
  }

  @override
  bool get isConfigured => _apiKey.isNotEmpty;

  @override
  Future<Result<GeminiGenerateResponse>> generateJson({
    required List<GeminiContent> contents,
    GeminiContent? systemInstruction,
    Map<String, dynamic>? responseSchema,
    String? model,
    double temperature = 0.1,
    int maxOutputTokens = 2048,
    Duration? timeout,
  }) {
    return generateContent(
      GeminiGenerateRequest(
        model: model,
        contents: contents,
        systemInstruction: systemInstruction,
        generationConfig: GeminiGenerationConfig(
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
          responseMimeType: 'application/json',
          responseSchema: responseSchema,
        ),
      ),
      timeout: timeout,
    );
  }

  @override
  Future<Result<GeminiGenerateResponse>> generateText({
    required List<GeminiContent> contents,
    GeminiContent? systemInstruction,
    String? model,
    double temperature = 0.4,
    int maxOutputTokens = 2048,
    Duration? timeout,
  }) {
    return generateContent(
      GeminiGenerateRequest(
        model: model,
        contents: contents,
        systemInstruction: systemInstruction,
        generationConfig: GeminiGenerationConfig(
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
        ),
      ),
      timeout: timeout,
    );
  }

  @override
  Future<Result<GeminiGenerateResponse>> generateContent(
    GeminiGenerateRequest request, {
    Duration? timeout,
  }) async {
    if (!isConfigured) {
      return const Result.failure(
        AppException(
          message:
              'Chưa cấu hình khóa Gemini AI (GEMINI_API_KEY). Bạn vẫn có thể nhập giao dịch thủ công.',
          type: AppErrorType.unauthorized,
        ),
      );
    }

    final effectiveModel = _resolveModel(request.model ?? _defaultModel);
    final uri = GeminiConfig.generateContentUri(effectiveModel);
    final effectiveTimeout = timeout ?? defaultTimeout;
    final delayFn = sleep ?? Future<void>.delayed;
    final encodedBody = jsonEncode(request.toJson());

    var attempt = 0;
    while (true) {
      try {
        final response = await _httpClient
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json; charset=utf-8',
                'x-goog-api-key': _apiKey,
              },
              body: encodedBody,
            )
            .timeout(effectiveTimeout);

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is! Map<String, dynamic>) {
            return const Result.failure(
              AppException(
                message: 'Phản hồi từ trợ lý AI không đúng định dạng JSON.',
                type: AppErrorType.aiService,
              ),
            );
          }
          return Result.success(GeminiGenerateResponse.fromApiJson(decoded));
        }

        final mappedHttpError = GeminiErrorMapper.fromHttpResponse(
          response.statusCode,
          '',
        );
        if (attempt < _maxRetries &&
            GeminiErrorMapper.isRetryableStatusCode(response.statusCode)) {
          final delay = initialRetryDelay * (1 << attempt);
          attempt++;
          await delayFn(delay);
          continue;
        }
        return Result.failure(mappedHttpError);
      } catch (error) {
        if (attempt < _maxRetries &&
            GeminiErrorMapper.isRetryableError(error)) {
          final delay = initialRetryDelay * (1 << attempt);
          attempt++;
          await delayFn(delay);
          continue;
        }
        return Result.failure(GeminiErrorMapper.fromException(error));
      }
    }
  }

  /// Đóng HTTP client nội bộ khi không còn sử dụng.
  void dispose() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}

/// Provider dùng chung cho [GeminiClient] toàn ứng dụng.
final geminiClientProvider = Provider<GeminiClient>((ref) {
  final client = HttpGeminiClient();
  ref.onDispose(client.dispose);
  return client;
});

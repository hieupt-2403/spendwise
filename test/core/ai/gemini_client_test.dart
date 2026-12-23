import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:spendwise/core/ai/gemini_client.dart';
import 'package:spendwise/core/ai/gemini_config.dart';
import 'package:spendwise/core/ai/gemini_models.dart';
import 'package:spendwise/core/errors/app_exception.dart';

void main() {
  group('HttpGeminiClient', () {
    test('trả lỗi unauthorized khi thiếu GEMINI_API_KEY và không gọi HTTP',
        () async {
      var httpCalls = 0;
      final client = HttpGeminiClient(
        apiKey: '   ',
        httpClient: MockClient((_) async {
          httpCalls++;
          return http.Response('{}', 200);
        }),
      );

      expect(client.isConfigured, isFalse);

      final result = await client.generateText(
        contents: const [
          GeminiContent(parts: [GeminiTextPart('Xin chào')]),
        ],
      );

      expect(httpCalls, 0);
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull?.type, AppErrorType.unauthorized);
      expect(result.errorOrNull?.message, contains('GEMINI_API_KEY'));
    });

    test(
        'gửi đúng endpoint, header x-goog-api-key, decode UTF-8 và bỏ qua thought parts',
        () async {
      expect(GeminiConfig.defaultModel, 'gemini-3.5-flash-lite');
      expect(
        GeminiConfig.generateContentUri('models/gemini-3.5-flash-lite')
            .toString(),
        '${GeminiConfig.baseUrl}/models/gemini-3.5-flash-lite:generateContent',
      );

      late http.Request capturedRequest;
      final client = HttpGeminiClient(
        apiKey: 'secret-test-key',
        httpClient: MockClient((request) async {
          capturedRequest = request;
          final bodyBytes = utf8.encode(
            jsonEncode({
              'candidates': [
                {
                  'finishReason': 'STOP',
                  'content': {
                    'parts': [
                      {'thought': true, 'text': 'suy luận nội bộ'},
                      {'text': '{"merchantName":"Phở Thìn","amount":65000}'},
                    ],
                  },
                },
              ],
              'usageMetadata': {
                'promptTokenCount': 120,
                'candidatesTokenCount': 45,
              },
            }),
          );
          return http.Response.bytes(bodyBytes, 200);
        }),
      );

      final result = await client.generateJson(
        systemInstruction: const GeminiContent(
          role: 'system',
          parts: [GeminiTextPart('Trả về JSON')],
        ),
        contents: const [
          GeminiContent(
            parts: [
              GeminiTextPart('Đọc hóa đơn'),
              GeminiInlineDataPart(
                mimeType: 'image/jpeg',
                base64Data: 'AQID',
              ),
            ],
          ),
        ],
        responseSchema: const {
          'type': 'OBJECT',
          'properties': {
            'amount': {'type': 'NUMBER'},
          },
        },
      );

      expect(
        capturedRequest.url.toString(),
        '${GeminiConfig.baseUrl}/models/${GeminiConfig.defaultModel}:generateContent',
      );
      expect(capturedRequest.url.queryParameters, isEmpty);
      expect(capturedRequest.headers['x-goog-api-key'], 'secret-test-key');
      expect(
        capturedRequest.headers['Content-Type'],
        contains('application/json'),
      );

      final decodedBody =
          jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      expect(
        (decodedBody['generationConfig'] as Map)['responseMimeType'],
        'application/json',
      );
      expect(decodedBody['systemInstruction'], isNotNull);

      expect(result.isSuccess, isTrue);
      final data = result.dataOrNull!;
      expect(data.text, '{"merchantName":"Phở Thìn","amount":65000}');
      expect(data.text, isNot(contains('suy luận nội bộ')));
      expect(data.promptTokenCount, 120);
      expect(data.candidatesTokenCount, 45);
    });

    test('retry theo backoff 1s -> 2s khi gặp 503 và thành công ở lần 3',
        () async {
      var attempts = 0;
      final delays = <Duration>[];

      final client = HttpGeminiClient(
        apiKey: 'secret-test-key',
        maxRetries: 2,
        initialRetryDelay: const Duration(seconds: 1),
        sleep: (delay) async => delays.add(delay),
        httpClient: MockClient((_) async {
          attempts++;
          if (attempts < 3) {
            return http.Response('Service Unavailable', 503);
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'candidates': [
                  {
                    'finishReason': 'STOP',
                    'content': {
                      'parts': [
                        {'text': '{"ok":true}'},
                      ],
                    },
                  },
                ],
              }),
            ),
            200,
          );
        }),
      );

      final result = await client.generateText(
        contents: const [
          GeminiContent(parts: [GeminiTextPart('Ping')]),
        ],
      );

      expect(result.isSuccess, isTrue);
      expect(attempts, 3);
      expect(delays, const [Duration(seconds: 1), Duration(seconds: 2)]);
    });

    test('retry khi timeout và trả lỗi timeout thân thiện khi hết lượt',
        () async {
      var attempts = 0;
      final delays = <Duration>[];

      final client = HttpGeminiClient(
        apiKey: 'secret-test-key',
        defaultTimeout: const Duration(milliseconds: 20),
        maxRetries: 2,
        initialRetryDelay: const Duration(seconds: 1),
        sleep: (delay) async => delays.add(delay),
        httpClient: MockClient((_) async {
          attempts++;
          await Future<void>.delayed(const Duration(milliseconds: 80));
          return http.Response('{}', 200);
        }),
      );

      final result = await client.generateText(
        contents: const [
          GeminiContent(parts: [GeminiTextPart('Slow')]),
        ],
      );

      expect(result.isFailure, isTrue);
      expect(attempts, 3);
      expect(delays, const [Duration(seconds: 1), Duration(seconds: 2)]);
      expect(result.errorOrNull?.type, AppErrorType.timeout);
    });

    test('retry khi ClientException / HTTP 429 rồi thất bại thân thiện',
        () async {
      var attempts = 0;
      final delays = <Duration>[];

      final client = HttpGeminiClient(
        apiKey: 'secret-test-key',
        maxRetries: 2,
        initialRetryDelay: const Duration(seconds: 1),
        sleep: (delay) async => delays.add(delay),
        httpClient: MockClient((_) async {
          attempts++;
          if (attempts == 1) {
            throw http.ClientException('XMLHttpRequest error');
          }
          return http.Response('{"error":"quota"}', 429);
        }),
      );

      final result = await client.generateText(
        contents: const [
          GeminiContent(parts: [GeminiTextPart('Quota')]),
        ],
      );

      expect(result.isFailure, isTrue);
      expect(attempts, 3);
      expect(delays, const [Duration(seconds: 1), Duration(seconds: 2)]);
      expect(result.errorOrNull?.type, AppErrorType.aiService);
    });

    test('KHÔNG retry lỗi 400/401/403/404/413 và không lộ raw body hoặc API key',
        () async {
      for (final code in const [400, 401, 403, 404, 413]) {
        var attempts = 0;
        final client = HttpGeminiClient(
          apiKey: 'super-secret-gemini-key',
          maxRetries: 2,
          sleep: (_) async {},
          httpClient: MockClient((_) async {
            attempts++;
            return http.Response(
              'RAW_ERROR_BODY super-secret-gemini-key internal stack trace',
              code,
            );
          }),
        );

        final result = await client.generateText(
          contents: const [
            GeminiContent(parts: [GeminiTextPart('Test')]),
          ],
        );

        expect(attempts, 1, reason: 'HTTP $code không được phép retry');
        expect(result.isFailure, isTrue);
        final msg = result.errorOrNull!.message;
        expect(msg, isNot(contains('RAW_ERROR_BODY')));
        expect(msg, isNot(contains('super-secret-gemini-key')));
      }
    });

    test('xử lý promptFeedback blockReason, SAFETY finishReason và candidates rỗng',
        () async {
      final blockedClient = HttpGeminiClient(
        apiKey: 'key',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'promptFeedback': {'blockReason': 'SAFETY'},
            }),
            200,
          ),
        ),
      );
      final blockedRes = await blockedClient.generateText(
        contents: const [GeminiContent(parts: [GeminiTextPart('x')])],
      );
      expect(blockedRes.isFailure, isTrue);
      expect(blockedRes.errorOrNull?.type, AppErrorType.aiService);

      final safetyCandidateClient = HttpGeminiClient(
        apiKey: 'key',
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'candidates': [
                {'finishReason': 'SAFETY'},
              ],
            }),
            200,
          ),
        ),
      );
      final safetyRes = await safetyCandidateClient.generateText(
        contents: const [GeminiContent(parts: [GeminiTextPart('x')])],
      );
      expect(safetyRes.isFailure, isTrue);
      expect(safetyRes.errorOrNull?.type, AppErrorType.aiService);

      final emptyClient = HttpGeminiClient(
        apiKey: 'key',
        httpClient: MockClient(
          (_) async => http.Response(jsonEncode({'candidates': []}), 200),
        ),
      );
      final emptyRes = await emptyClient.generateText(
        contents: const [GeminiContent(parts: [GeminiTextPart('x')])],
      );
      expect(emptyRes.isFailure, isTrue);
      expect(emptyRes.errorOrNull?.type, AppErrorType.aiService);

      final brokenJsonClient = HttpGeminiClient(
        apiKey: 'key',
        httpClient: MockClient((_) async => http.Response('{not-json', 200)),
      );
      final brokenRes = await brokenJsonClient.generateText(
        contents: const [GeminiContent(parts: [GeminiTextPart('x')])],
      );
      expect(brokenRes.isFailure, isTrue);
      expect(brokenRes.errorOrNull?.type, AppErrorType.aiService);
    });
  });
}

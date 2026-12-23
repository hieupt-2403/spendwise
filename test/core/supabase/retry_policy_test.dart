import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/core/supabase/retry_policy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('RetryPolicy', () {
    test('trả về kết quả ngay khi thành công ở lần đầu (0 lần delay)', () async {
      final delays = <Duration>[];
      final policy = RetryPolicy(
        sleep: (d) async => delays.add(d),
      );

      var attempts = 0;
      final result = await policy.execute<String>(() async {
        attempts++;
        return 'ok';
      });

      expect(result, 'ok');
      expect(attempts, 1);
      expect(delays, isEmpty);
    });

    test('retry theo cấp số nhân 1s -> 2s -> 4s tối đa 3 lần khi lỗi tạm thời', () async {
      final delays = <Duration>[];
      final policy = RetryPolicy(
        sleep: (d) async => delays.add(d),
      );

      var attempts = 0;
      await expectLater(
        () => policy.execute<void>(() async {
          attempts++;
          throw TimeoutException('request timed out');
        }),
        throwsA(isA<TimeoutException>()),
      );

      expect(attempts, 4);
      expect(
        delays,
        const [
          Duration(seconds: 1),
          Duration(seconds: 2),
          Duration(seconds: 4),
        ],
      );
    });

    test('thành công sau khi retry lỗi 5xx/network tạm thời', () async {
      final delays = <Duration>[];
      final policy = RetryPolicy(
        sleep: (d) async => delays.add(d),
      );

      var attempts = 0;
      final result = await policy.execute<int>(() async {
        attempts++;
        if (attempts == 1) {
          throw const AuthException('Service Unavailable', statusCode: '503');
        }
        if (attempts == 2) {
          throw const AppException(
            message: 'Mất kết nối',
            type: AppErrorType.network,
          );
        }
        return 42;
      });

      expect(result, 42);
      expect(attempts, 3);
      expect(
        delays,
        const [
          Duration(seconds: 1),
          Duration(seconds: 2),
        ],
      );
    });

    test('timeout cứng khi action chạy vượt ngưỡng quy định', () async {
      final delays = <Duration>[];
      final policy = RetryPolicy(
        maxRetries: 1,
        sleep: (d) async => delays.add(d),
      );

      var attempts = 0;
      await expectLater(
        () => policy.execute<void>(
          () async {
            attempts++;
            await Future<void>.delayed(const Duration(milliseconds: 80));
          },
          timeout: const Duration(milliseconds: 10),
        ),
        throwsA(isA<TimeoutException>()),
      );

      expect(attempts, 2);
      expect(delays, const [Duration(seconds: 1)]);
    });

    test('không retry lỗi 4xx (400/401/403/422) hoặc lỗi nghiệp vụ', () async {
      final delays = <Duration>[];
      final policy = RetryPolicy(
        sleep: (d) async => delays.add(d),
      );

      for (final code in ['400', '401', '403', '422']) {
        var attempts = 0;
        await expectLater(
          () => policy.execute<void>(() async {
            attempts++;
            throw AuthException('client error $code', statusCode: code);
          }),
          throwsA(isA<AuthException>()),
        );
        expect(attempts, 1, reason: 'HTTP $code không được retry');
      }

      var pgAttempts = 0;
      await expectLater(
        () => policy.execute<void>(() async {
          pgAttempts++;
          throw const PostgrestException(
            message: 'violates foreign key constraint',
            code: '23503',
          );
        }),
        throwsA(isA<PostgrestException>()),
      );
      expect(pgAttempts, 1);

      var validationAttempts = 0;
      await expectLater(
        () => policy.execute<void>(() async {
          validationAttempts++;
          throw const AppException(
            message: 'Dữ liệu không hợp lệ',
            type: AppErrorType.validation,
          );
        }),
        throwsA(isA<AppException>()),
      );
      expect(validationAttempts, 1);
      expect(delays, isEmpty);
    });
  });
}

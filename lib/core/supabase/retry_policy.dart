import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../errors/app_exception.dart';

/// Chính sách timeout và thử lại theo cấp số nhân (1s -> 2s -> 4s) cho tác vụ Auth/Sync.
class RetryPolicy {
  const RetryPolicy({
    this.maxRetries = defaultMaxRetries,
    this.initialDelay = defaultInitialDelay,
    this.sleep,
  });

  static const Duration authTimeout = Duration(seconds: 15);
  static const Duration syncTimeout = Duration(seconds: 20);
  static const int defaultMaxRetries = 3;
  static const Duration defaultInitialDelay = Duration(seconds: 1);

  final int maxRetries;
  final Duration initialDelay;
  final Future<void> Function(Duration delay)? sleep;

  /// Thực thi [action] kèm timeout và retry nếu lỗi thuộc nhóm tạm thời.
  Future<T> execute<T>(
    Future<T> Function() action, {
    Duration timeout = authTimeout,
    int? maxRetries,
    bool Function(Object error)? shouldRetry,
  }) async {
    final effectiveMaxRetries = maxRetries ?? this.maxRetries;
    final retryCheck = shouldRetry ?? isRetryable;
    final delayFn = sleep ?? Future<void>.delayed;

    var attempt = 0;
    while (true) {
      try {
        return await action().timeout(timeout);
      } catch (error) {
        if (attempt >= effectiveMaxRetries || !retryCheck(error)) {
          rethrow;
        }
        final delay = initialDelay * (1 << attempt);
        attempt++;
        await delayFn(delay);
      }
    }
  }

  /// Chỉ retry lỗi timeout, lỗi mạng tạm thời hoặc HTTP 5xx; dừng ngay với lỗi 4xx/nghiệp vụ.
  static bool isRetryable(Object error) {
    if (error is TimeoutException) {
      return true;
    }

    if (error is AppException) {
      return error.type == AppErrorType.timeout ||
          error.type == AppErrorType.network;
    }

    if (error is AuthException) {
      final status = int.tryParse(error.statusCode ?? '');
      if (status != null) {
        if (status == 408 || status == 429) {
          return status == 408;
        }
        if (status >= 400 && status < 500) {
          return false;
        }
        if (status >= 500) {
          return true;
        }
      }
      return _looksLikeTransientNetwork(error.message);
    }

    if (error is PostgrestException) {
      final code = (error.code ?? '').toUpperCase();
      if (code.startsWith('22') ||
          code.startsWith('23') ||
          code.startsWith('42') ||
          code.startsWith('PGRST')) {
        return false;
      }
      final status = int.tryParse(code);
      if (status != null) {
        if (status >= 400 && status < 500) {
          return status == 408;
        }
        if (status >= 500) {
          return true;
        }
      }
      return _looksLikeTransientNetwork('${error.message} ${error.details ?? ''}');
    }

    final typeName = error.runtimeType.toString().toLowerCase();
    if (typeName.contains('socketexception')) {
      return true;
    }

    return _looksLikeTransientNetwork(error.toString());
  }

  static bool _looksLikeTransientNetwork(String raw) {
    final lower = raw.toLowerCase();
    return lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('connection closed') ||
        lower.contains('clientexception') ||
        lower.contains('xmlhttprequest') ||
        lower.contains('network is unreachable') ||
        lower.contains('timed out') ||
        lower.contains('timeout') ||
        lower.contains('502') ||
        lower.contains('503') ||
        lower.contains('504');
  }
}

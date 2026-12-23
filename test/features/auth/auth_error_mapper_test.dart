import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/features/auth/data/auth_error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AuthErrorMapper', () {
    test('ánh xạ sai mật khẩu / thông tin đăng nhập sang tiếng Việt không lộ raw message', () {
      final mapped = AuthErrorMapper.map(
        const AuthException(
          'Invalid login credentials',
          statusCode: '400',
          code: 'invalid_credentials',
        ),
      );
      expect(mapped.type, AppErrorType.unauthorized);
      expect(mapped.message.toLowerCase(), contains('email hoặc mật khẩu'));
      expect(mapped.message, isNot(contains('Invalid login credentials')));
    });

    test('ánh xạ email chưa xác minh và email đã tồn tại', () {
      final unverified = AuthErrorMapper.map(
        const AuthException(
          'Email not confirmed',
          statusCode: '400',
          code: 'email_not_confirmed',
        ),
      );
      expect(unverified.type, AppErrorType.unauthorized);
      expect(unverified.message.toLowerCase(), contains('xác minh'));

      final duplicate = AuthErrorMapper.map(
        const AuthException(
          'User already registered',
          statusCode: '422',
          code: 'user_already_exists',
        ),
      );
      expect(duplicate.type, AppErrorType.validation);
      expect(duplicate.message.toLowerCase(), contains('đã được đăng ký'));
    });

    test('ánh xạ otp_expired, callback error, timeout và mất mạng', () {
      final expired = AuthErrorMapper.mapCallbackError(
        errorCode: 'otp_expired',
        errorDescription: 'Email link is invalid or has expired',
      );
      expect(expired.type, AppErrorType.unauthorized);
      expect(expired.message.toLowerCase(), contains('hết hạn'));

      final accessDenied = AuthErrorMapper.mapCallbackError(
        errorCode: 'access_denied',
      );
      expect(accessDenied.type, AppErrorType.unauthorized);
      expect(accessDenied.message.toLowerCase(), contains('hủy'));

      final timeout = AuthErrorMapper.map(TimeoutException('timeout'));
      expect(timeout.type, AppErrorType.timeout);
      expect(timeout.message.toLowerCase(), contains('thời gian chờ'));

      final network = AuthErrorMapper.map(
        Exception('SocketException: Failed host lookup'),
      );
      expect(network.type, AppErrorType.network);
      expect(network.message.toLowerCase(), contains('kết nối mạng'));
      expect(network.message, isNot(contains('SocketException')));
    });

    test('ánh xạ lỗi rate limit và lỗi PostgreSQL RLS / FK an toàn', () {
      final rateLimit = AuthErrorMapper.map(
        const AuthException(
          'For security purposes, you can only request this after 59 seconds',
          statusCode: '429',
          code: 'over_email_send_rate_limit',
        ),
      );
      expect(rateLimit.type, AppErrorType.validation);
      expect(rateLimit.message.toLowerCase(), contains('quá nhanh'));

      final rls = AuthErrorMapper.map(
        const PostgrestException(
          message: 'new row violates row-level security policy',
          code: '42501',
        ),
      );
      expect(rls.type, AppErrorType.unauthorized);
      expect(rls.message, isNot(contains('row-level security')));
    });
  });
}

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../errors/app_exception.dart';
import 'retry_policy.dart';

/// Thứ tự đồng bộ 11 bảng từ cha -> con.
const List<String> kSyncTableNames = [
  'profiles',
  'wallets',
  'categories',
  'recurring_rules',
  'transactions',
  'budgets',
  'saving_goals',
  'saving_goal_contributions',
  'split_bills',
  'split_bill_participants',
  'ai_chat_messages',
];

/// Ghi nhận trạng thái khởi tạo thành công của Supabase SDK trong `main.dart`.
abstract final class SupabaseRuntimeState {
  static bool isInitialized = false;
}

/// Sự kiện thay đổi phiên xác thực đã chuẩn hóa.
enum AuthChangeType {
  initialSession,
  signedIn,
  signedOut,
  passwordRecovery,
  tokenRefreshed,
  userUpdated,
  error,
}

/// Ảnh chụp phiên người dùng từ Supabase Auth.
class AuthSessionSnapshot extends Equatable {
  const AuthSessionSnapshot({
    required this.userId,
    this.email,
    this.displayName,
    this.provider = 'email',
    this.isEmailVerified = true,
  });

  final String userId;
  final String? email;
  final String? displayName;
  final String provider;
  final bool isEmailVerified;

  @override
  List<Object?> get props => [
        userId,
        email,
        displayName,
        provider,
        isEmailVerified,
      ];
}

/// Ảnh chụp sự kiện `onAuthStateChange` (gồm cả lỗi callback deep link/URL).
class AuthChangeSnapshot extends Equatable {
  const AuthChangeSnapshot({
    required this.type,
    this.session,
    this.errorCode,
    this.errorMessage,
  });

  final AuthChangeType type;
  final AuthSessionSnapshot? session;
  final String? errorCode;
  final String? errorMessage;

  @override
  List<Object?> get props => [type, session, errorCode, errorMessage];
}

/// Kết quả đăng nhập / đăng ký Email từ [SupabaseGateway].
class AuthActionResult extends Equatable {
  const AuthActionResult({
    required this.session,
    this.userId,
    this.email,
    this.requiresEmailVerification = false,
  });

  final AuthSessionSnapshot? session;
  final String? userId;
  final String? email;
  final bool requiresEmailVerification;

  @override
  List<Object?> get props => [
        session,
        userId,
        email,
        requiresEmailVerification,
      ];
}

/// Handle đóng kênh Realtime khi người dùng đăng xuất hoặc hủy controller.
abstract interface class RealtimeChannelHandle {
  Future<void> unsubscribe();
}

/// Giao diện trừu tượng đóng gói toàn bộ lời gọi `supabase_flutter` và phụ thuộc nền tảng.
abstract interface class SupabaseGateway {
  bool get isAvailable;
  AuthSessionSnapshot? get currentSession;
  Stream<AuthChangeSnapshot> get onAuthStateChange;

  Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthActionResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  Future<void> resendVerificationEmail(String email);
  Future<void> sendPasswordResetEmail(String email);
  Future<void> updatePassword(String newPassword);
  Future<void> signInWithGoogleOAuth({String? redirectTo});
  Future<void> signOut();

  /// Truy vấn bằng `gte` (`updated_at >= updatedAtOrAfterUtc`) khi `updatedAtOrAfterUtc != null`.
  Future<List<Map<String, dynamic>>> pullTableUpdatedAfter({
    required String tableName,
    required String userId,
    DateTime? updatedAtOrAfterUtc,
  });

  Future<List<Map<String, dynamic>>> upsertTableRows({
    required String tableName,
    required List<Map<String, dynamic>> rows,
  });

  RealtimeChannelHandle subscribeUserSyncChanges({
    required String userId,
    required void Function() onDatabaseChanged,
    void Function(bool isConnected)? onStatusChanged,
  });
}

/// Triển khai [SupabaseGateway] dùng `supabase_flutter`.
class SupabaseFlutterGateway implements SupabaseGateway {
  SupabaseFlutterGateway(this._client);

  static const String androidRedirectUri = 'io.spendwise.app://login-callback/';

  final SupabaseClient _client;

  String get _defaultRedirectTo =>
      kIsWeb ? Uri.base.origin : androidRedirectUri;

  @override
  bool get isAvailable => true;

  @override
  AuthSessionSnapshot? get currentSession {
    final session = _client.auth.currentSession;
    return session == null ? null : _toSessionSnapshot(session);
  }

  @override
  Stream<AuthChangeSnapshot> get onAuthStateChange {
    return Stream<AuthChangeSnapshot>.multi((controller) {
      if (kIsWeb) {
        final uriError = _extractCallbackError(Uri.base);
        if (uriError != null) {
          controller.add(uriError);
        }
      }

      final subscription = _client.auth.onAuthStateChange.listen(
        (authState) {
          final session = authState.session;
          final snapshot = session == null ? null : _toSessionSnapshot(session);
          final type = switch (authState.event) {
            AuthChangeEvent.initialSession => AuthChangeType.initialSession,
            AuthChangeEvent.passwordRecovery => AuthChangeType.passwordRecovery,
            AuthChangeEvent.signedIn => AuthChangeType.signedIn,
            AuthChangeEvent.signedOut => AuthChangeType.signedOut,
            AuthChangeEvent.tokenRefreshed => AuthChangeType.tokenRefreshed,
            AuthChangeEvent.userUpdated => AuthChangeType.userUpdated,
            _ => AuthChangeType.tokenRefreshed,
          };
          controller.add(AuthChangeSnapshot(type: type, session: snapshot));
        },
        onError: (Object error, StackTrace stackTrace) {
          if (error is AuthException) {
            controller.add(
              AuthChangeSnapshot(
                type: AuthChangeType.error,
                errorCode: error.code,
                errorMessage: error.message,
              ),
            );
          } else {
            controller.add(
              AuthChangeSnapshot(
                type: AuthChangeType.error,
                errorMessage: error.toString(),
              ),
            );
          }
        },
      );

      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth
        .signInWithPassword(email: email, password: password)
        .timeout(RetryPolicy.authTimeout);

    final session = response.session;
    return AuthActionResult(
      session: session == null ? null : _toSessionSnapshot(session),
      userId: response.user?.id ?? session?.user.id,
      email: response.user?.email ?? session?.user.email ?? email,
      requiresEmailVerification: false,
    );
  }

  @override
  Future<AuthActionResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final trimmedName = displayName?.trim();
    final response = await _client.auth
        .signUp(
          email: email,
          password: password,
          emailRedirectTo: _defaultRedirectTo,
          data: trimmedName != null && trimmedName.isNotEmpty
              ? {'display_name': trimmedName, 'full_name': trimmedName}
              : null,
        )
        .timeout(RetryPolicy.authTimeout);

    final user = response.user;
    final session = response.session;
    if (session == null &&
        user != null &&
        (user.identities == null || user.identities!.isEmpty)) {
      throw const AuthException(
        'User already registered',
        statusCode: '422',
        code: 'user_already_exists',
      );
    }

    return AuthActionResult(
      session: session == null ? null : _toSessionSnapshot(session),
      userId: user?.id ?? session?.user.id,
      email: user?.email ?? session?.user.email ?? email,
      requiresEmailVerification: session == null,
    );
  }

  @override
  Future<void> resendVerificationEmail(String email) {
    return _client.auth
        .resend(
          type: OtpType.signup,
          email: email,
          emailRedirectTo: _defaultRedirectTo,
        )
        .timeout(RetryPolicy.authTimeout);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) {
    return _client.auth
        .resetPasswordForEmail(email, redirectTo: _defaultRedirectTo)
        .timeout(RetryPolicy.authTimeout);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    await _client.auth
        .updateUser(UserAttributes(password: newPassword))
        .timeout(RetryPolicy.authTimeout);
  }

  @override
  Future<void> signInWithGoogleOAuth({String? redirectTo}) async {
    final launched = await _client.auth
        .signInWithOAuth(
          OAuthProvider.google,
          redirectTo: redirectTo ?? _defaultRedirectTo,
          authScreenLaunchMode: kIsWeb
              ? LaunchMode.platformDefault
              : LaunchMode.externalApplication,
        )
        .timeout(RetryPolicy.authTimeout);

    if (!launched) {
      throw const AppException(
        message:
            'Không thể mở trang đăng nhập Google. Vui lòng kiểm tra trình duyệt hoặc tắt chặn cửa sổ bật lên rồi thử lại.',
        type: AppErrorType.network,
      );
    }
  }

  @override
  Future<void> signOut() {
    return _client.auth.signOut().timeout(RetryPolicy.authTimeout);
  }

  @override
  Future<List<Map<String, dynamic>>> pullTableUpdatedAfter({
    required String tableName,
    required String userId,
    DateTime? updatedAtOrAfterUtc,
  }) async {
    var query = _client.from(tableName).select();
    if (tableName == 'profiles') {
      query = query.eq('id', userId);
    } else if (tableName == 'categories') {
      query = query.eq('user_id', userId).eq('is_default', false);
    } else {
      query = query.eq('user_id', userId);
    }

    if (updatedAtOrAfterUtc != null) {
      query = query.gte(
        'updated_at',
        updatedAtOrAfterUtc.toUtc().toIso8601String(),
      );
    }

    final rows = await query
        .order('updated_at', ascending: true)
        .timeout(RetryPolicy.syncTimeout);

    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> upsertTableRows({
    required String tableName,
    required List<Map<String, dynamic>> rows,
  }) async {
    if (rows.isEmpty) return const [];
    final result = await _client
        .from(tableName)
        .upsert(rows, onConflict: 'id')
        .select()
        .timeout(RetryPolicy.syncTimeout);
    return result.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  @override
  RealtimeChannelHandle subscribeUserSyncChanges({
    required String userId,
    required void Function() onDatabaseChanged,
    void Function(bool isConnected)? onStatusChanged,
  }) {
    var channel = _client.channel('spendwise-sync-$userId');
    for (final table in kSyncTableNames) {
      final filterCol = table == 'profiles' ? 'id' : 'user_id';
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: filterCol,
          value: userId,
        ),
        callback: (_) => onDatabaseChanged(),
      );
    }

    channel.subscribe((status, [error]) {
      onStatusChanged?.call(status == RealtimeSubscribeStatus.subscribed);
    });

    return _SupabaseRealtimeChannelHandle(_client, channel);
  }

  AuthSessionSnapshot _toSessionSnapshot(Session session) {
    final user = session.user;
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final rawName =
        meta['display_name'] ?? meta['full_name'] ?? meta['name'];
    final displayName =
        rawName is String && rawName.trim().isNotEmpty ? rawName.trim() : null;

    final appProvider = user.appMetadata['provider']?.toString().toLowerCase();
    final hasGoogleIdentity =
        user.identities?.any((i) => i.provider.toLowerCase() == 'google') ??
            false;
    final provider =
        (appProvider == 'google' || hasGoogleIdentity) ? 'google' : 'email';

    return AuthSessionSnapshot(
      userId: user.id,
      email: user.email,
      displayName: displayName,
      provider: provider,
      isEmailVerified: (user.emailConfirmedAt ?? '').isNotEmpty,
    );
  }

  AuthChangeSnapshot? _extractCallbackError(Uri uri) {
    final params = <String, String>{...uri.queryParameters};
    if (uri.fragment.isNotEmpty) {
      try {
        final normalizedFragment = uri.fragment.startsWith('?')
            ? uri.fragment.substring(1)
            : uri.fragment;
        if (normalizedFragment.contains('=')) {
          params.addAll(Uri.splitQueryString(normalizedFragment));
        }
      } catch (_) {
        // Bỏ qua nếu fragment không phải query string.
      }
    }

    final errorCode = params['error_code'];
    final error = params['error'];
    final description = params['error_description'];
    if ((errorCode != null && errorCode.isNotEmpty) ||
        (error != null && error.isNotEmpty)) {
      return AuthChangeSnapshot(
        type: AuthChangeType.error,
        errorCode: errorCode ?? error,
        errorMessage: description ?? error,
      );
    }
    return null;
  }
}

class _SupabaseRealtimeChannelHandle implements RealtimeChannelHandle {
  const _SupabaseRealtimeChannelHandle(this._client, this._channel);

  final SupabaseClient _client;
  final RealtimeChannel _channel;

  @override
  Future<void> unsubscribe() async {
    await _client.removeChannel(_channel);
  }
}

class _NoopRealtimeChannelHandle implements RealtimeChannelHandle {
  const _NoopRealtimeChannelHandle();

  @override
  Future<void> unsubscribe() async {}
}

/// Fallback an toàn khi chưa cấu hình `--dart-define` Supabase hoặc khởi tạo lỗi.
class UnavailableSupabaseGateway implements SupabaseGateway {
  const UnavailableSupabaseGateway();

  static const AppException _unconfiguredError = AppException(
    message:
        'Dịch vụ đám mây chưa được cấu hình. Bạn vẫn có thể sử dụng ứng dụng ở chế độ Guest.',
    type: AppErrorType.network,
  );

  @override
  bool get isAvailable => false;

  @override
  AuthSessionSnapshot? get currentSession => null;

  @override
  Stream<AuthChangeSnapshot> get onAuthStateChange => const Stream.empty();

  @override
  Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw _unconfiguredError;
  }

  @override
  Future<AuthActionResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    throw _unconfiguredError;
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    throw _unconfiguredError;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    throw _unconfiguredError;
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    throw _unconfiguredError;
  }

  @override
  Future<void> signInWithGoogleOAuth({String? redirectTo}) async {
    throw _unconfiguredError;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<List<Map<String, dynamic>>> pullTableUpdatedAfter({
    required String tableName,
    required String userId,
    DateTime? updatedAtOrAfterUtc,
  }) async {
    throw _unconfiguredError;
  }

  @override
  Future<List<Map<String, dynamic>>> upsertTableRows({
    required String tableName,
    required List<Map<String, dynamic>> rows,
  }) async {
    throw _unconfiguredError;
  }

  @override
  RealtimeChannelHandle subscribeUserSyncChanges({
    required String userId,
    required void Function() onDatabaseChanged,
    void Function(bool isConnected)? onStatusChanged,
  }) {
    return const _NoopRealtimeChannelHandle();
  }
}

/// Provider Riverpod cung cấp [SupabaseGateway] hoặc fallback an toàn khi thiếu cấu hình.
final supabaseGatewayProvider = Provider<SupabaseGateway>((ref) {
  if (!SupabaseRuntimeState.isInitialized) {
    return const UnavailableSupabaseGateway();
  }
  return SupabaseFlutterGateway(Supabase.instance.client);
});

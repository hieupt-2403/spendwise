import 'dart:async';
import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/result.dart';
import '../../../core/supabase/retry_policy.dart';
import '../../../core/supabase/supabase_gateway.dart';
import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_validators.dart';
import 'auth_error_mapper.dart';

/// Triển khai [AuthRepository] tích hợp Guest mode, cache offline và Supabase Auth.
/// Không phụ thuộc vào `lib/features/sync/` (giữ kiến trúc phụ thuộc 1 chiều).
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required this._db,
    required this._gateway,
    required this._profileRepository,
    this._retryPolicy = const RetryPolicy(),
  }) {
    _authSubscription = _gateway.onAuthStateChange.listen(_onGatewayAuthEvent);
  }

  static const String sessionModeKey = 'auth_session_mode';
  static const String cachedSessionKey = 'auth_cached_session';

  final AppDatabase _db;
  final SupabaseGateway _gateway;
  final ProfileRepository _profileRepository;
  final RetryPolicy _retryPolicy;

  final StreamController<AuthSession> _sessionController =
      StreamController<AuthSession>.broadcast();
  final StreamController<AppException> _callbackErrorController =
      StreamController<AppException>.broadcast();

  StreamSubscription<AuthChangeSnapshot>? _authSubscription;
  AuthSession _currentSession = const AuthSession.initializing();
  bool _isHandlingDirectAuthCall = false;
  bool _disposed = false;

  void _emitSession(AuthSession session) {
    _currentSession = session;
    if (!_disposed && !_sessionController.isClosed) {
      _sessionController.add(session);
    }
  }

  Future<void> _onGatewayAuthEvent(AuthChangeSnapshot event) async {
    if (_disposed) return;

    switch (event.type) {
      case AuthChangeType.error:
        final mapped = AuthErrorMapper.mapCallbackError(
          errorCode: event.errorCode,
          errorDescription: event.errorMessage,
        );
        if (!_callbackErrorController.isClosed) {
          _callbackErrorController.add(mapped);
        }
      case AuthChangeType.passwordRecovery:
        final snapshot = event.session;
        if (snapshot != null) {
          await _finalizeAuthenticatedSnapshot(
            snapshot,
            isExplicitUserInput: false,
            isPasswordRecovery: true,
          );
        }
      case AuthChangeType.signedIn:
      case AuthChangeType.tokenRefreshed:
      case AuthChangeType.userUpdated:
      case AuthChangeType.initialSession:
        if (_isHandlingDirectAuthCall && event.type == AuthChangeType.signedIn) {
          return;
        }
        final snapshot = event.session;
        if (snapshot == null) {
          return;
        }
        if (event.type == AuthChangeType.tokenRefreshed &&
            _currentSession.isAuthenticated &&
            _currentSession.userId == snapshot.userId) {
          final updated = _sessionFromSnapshot(
            snapshot,
            isFromCache: false,
            isPasswordRecovery: _currentSession.isPasswordRecovery,
          );
          await _persistCachedSession(updated);
          _emitSession(updated);
          return;
        }
        await _finalizeAuthenticatedSnapshot(
          snapshot,
          isExplicitUserInput: false,
          isPasswordRecovery: _currentSession.isPasswordRecovery,
        );
      case AuthChangeType.signedOut:
        if (_currentSession.isAuthenticated) {
          // Chỉ phản ứng khi có sự kiện signOut tường minh từ gateway khi app đã online;
          // không xóa dữ liệu cá nhân tự động nếu người dùng đang giữ phiên cached offline.
          await _db.appSettingsDao.removeKey(sessionModeKey);
          await _db.appSettingsDao.removeKey(cachedSessionKey);
          _emitSession(const AuthSession.unauthenticated());
        }
    }
  }

  @override
  Future<AuthSession> loadInitialSession() async {
    try {
      final liveSnapshot = _gateway.currentSession;
      if (liveSnapshot != null) {
        final session = await _finalizeAuthenticatedSnapshot(
          liveSnapshot,
          isExplicitUserInput: false,
        );
        return session;
      }

      final mode = await _db.appSettingsDao.getValue(sessionModeKey);
      if (mode == 'authenticated') {
        final cachedJson = await _db.appSettingsDao.getValue(cachedSessionKey);
        if (cachedJson != null && cachedJson.trim().isNotEmpty) {
          final decoded = jsonDecode(cachedJson);
          if (decoded is Map<String, dynamic>) {
            final cached = AuthSession.fromCacheJson(decoded);
            if (cached != null) {
              _emitSession(cached);
              return cached;
            }
          }
        }
      }

      if (mode == 'guest') {
        const guest = AuthSession.guest();
        _emitSession(guest);
        return guest;
      }

      const unauth = AuthSession.unauthenticated();
      _emitSession(unauth);
      return unauth;
    } catch (_) {
      const unauth = AuthSession.unauthenticated();
      _emitSession(unauth);
      return unauth;
    }
  }

  @override
  Stream<AuthSession> watchSession() => _sessionController.stream;

  @override
  Stream<AppException> watchCallbackErrors() => _callbackErrorController.stream;

  @override
  Future<Result<AuthSession>> enterGuestMode() async {
    try {
      await _db.appSettingsDao.setValue(sessionModeKey, 'guest');
      await _db.appSettingsDao.removeKey(cachedSessionKey);
      const guest = AuthSession.guest();
      _emitSession(guest);
      return const Result.success(guest);
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<AuthSession>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    _isHandlingDirectAuthCall = true;
    try {
      final actionResult = await _retryPolicy.execute(
        () => _gateway.signInWithEmail(
          email: trimmedEmail,
          password: password,
        ),
        timeout: RetryPolicy.authTimeout,
      );

      final snapshot = actionResult.session ?? _gateway.currentSession;
      if (snapshot == null) {
        return const Result.failure(
          AppException(
            message: 'Không thể khởi tạo phiên đăng nhập. Vui lòng thử lại.',
            type: AppErrorType.unauthorized,
          ),
        );
      }

      final session = await _finalizeAuthenticatedSnapshot(
        snapshot,
        isExplicitUserInput: false,
      );
      return Result.success(session);
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    } finally {
      _isHandlingDirectAuthCall = false;
    }
  }

  @override
  Future<Result<AuthSignUpOutcome>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedName = displayName?.trim();
    final hasExplicitName = trimmedName != null && trimmedName.isNotEmpty;
    _isHandlingDirectAuthCall = true;
    try {
      final actionResult = await _retryPolicy.execute(
        () => _gateway.signUpWithEmail(
          email: trimmedEmail,
          password: password,
          displayName: hasExplicitName ? trimmedName : null,
        ),
        timeout: RetryPolicy.authTimeout,
      );

      final snapshot = actionResult.session;
      if (actionResult.requiresEmailVerification || snapshot == null) {
        return Result.success(
          AuthSignUpOutcome(
            session: null,
            requiresEmailVerification: true,
            email: actionResult.email ?? trimmedEmail,
          ),
        );
      }

      final session = await _finalizeAuthenticatedSnapshot(
        snapshot,
        explicitDisplayName: hasExplicitName ? trimmedName : null,
        isExplicitUserInput: hasExplicitName,
      );
      return Result.success(
        AuthSignUpOutcome(
          session: session,
          requiresEmailVerification: false,
          email: session.email ?? trimmedEmail,
        ),
      );
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    } finally {
      _isHandlingDirectAuthCall = false;
    }
  }

  @override
  Future<Result<void>> resendVerificationEmail(String email) async {
    try {
      await _retryPolicy.execute(
        () => _gateway.resendVerificationEmail(email.trim()),
        timeout: RetryPolicy.authTimeout,
      );
      return const Result.success(null);
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    try {
      await _retryPolicy.execute(
        () => _gateway.sendPasswordResetEmail(email.trim()),
        timeout: RetryPolicy.authTimeout,
      );
      return const Result.success(null);
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> updatePassword(String newPassword) async {
    try {
      await _retryPolicy.execute(
        () => _gateway.updatePassword(newPassword),
        timeout: RetryPolicy.authTimeout,
      );
      if (_currentSession.isAuthenticated && _currentSession.isPasswordRecovery) {
        final cleared = _currentSession.copyWith(isPasswordRecovery: false);
        await _persistCachedSession(cleared);
        _emitSession(cleared);
      }
      return const Result.success(null);
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> startGoogleOAuth() async {
    try {
      await _retryPolicy.execute(
        () => _gateway.signInWithGoogleOAuth(),
        timeout: RetryPolicy.authTimeout,
        maxRetries: 0,
      );
      return const Result.success(null);
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      try {
        await _gateway.signOut();
      } catch (_) {
        // Vẫn dọn sạch dữ liệu cục bộ nếu offline hoặc máy chủ tạm thời không phản hồi.
      }

      await _db.syncDao.clearUserData();
      _emitSession(const AuthSession.unauthenticated());
      return const Result.success(null);
    } catch (error) {
      return Result.failure(AuthErrorMapper.map(error));
    }
  }

  Future<AuthSession> _finalizeAuthenticatedSnapshot(
    AuthSessionSnapshot snapshot, {
    String? explicitDisplayName,
    required bool isExplicitUserInput,
    bool isPasswordRecovery = false,
  }) async {
    await _db.syncDao.claimGuestData(snapshot.userId);

    final resolvedName = AuthValidators.resolveFallbackDisplayName(
      providedName: explicitDisplayName,
      googleName: snapshot.displayName,
      email: snapshot.email,
    );

    final profileRes = await _profileRepository.ensureProfile(
      userId: snapshot.userId,
      displayName: resolvedName,
      isExplicitUserInput: isExplicitUserInput,
    );

    final profileName = profileRes.dataOrNull?.displayName ?? resolvedName;
    final session = _sessionFromSnapshot(
      snapshot,
      overrideDisplayName: profileName,
      isFromCache: false,
      isPasswordRecovery: isPasswordRecovery,
    );

    await _persistCachedSession(session);
    _emitSession(session);
    return session;
  }

  AuthSession _sessionFromSnapshot(
    AuthSessionSnapshot snapshot, {
    String? overrideDisplayName,
    required bool isFromCache,
    required bool isPasswordRecovery,
  }) {
    return AuthSession.authenticated(
      userId: snapshot.userId,
      email: snapshot.email,
      displayName: overrideDisplayName ??
          AuthValidators.resolveFallbackDisplayName(
            googleName: snapshot.displayName,
            email: snapshot.email,
          ),
      provider: AuthProviderType.fromStorage(snapshot.provider),
      isEmailVerified: snapshot.isEmailVerified,
      isFromCache: isFromCache,
      isPasswordRecovery: isPasswordRecovery,
    );
  }

  Future<void> _persistCachedSession(AuthSession session) async {
    await _db.appSettingsDao.setValue(sessionModeKey, 'authenticated');
    await _db.appSettingsDao.setValue(
      cachedSessionKey,
      jsonEncode(session.toCacheJson()),
    );
  }

  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    _sessionController.close();
    _callbackErrorController.close();
  }
}

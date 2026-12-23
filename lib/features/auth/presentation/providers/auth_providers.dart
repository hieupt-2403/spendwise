import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/supabase/supabase_gateway.dart';
import '../../data/drift_profile_repository.dart';
import '../../data/supabase_auth_repository.dart';
import '../../domain/auth_models.dart';
import '../../domain/auth_repository.dart';

/// Provider quản lý hồ sơ cá nhân cục bộ (`profiles`).
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftProfileRepository(db);
});

/// Provider xác thực (tách rời hoàn toàn khỏi `lib/features/sync/`).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final gateway = ref.watch(supabaseGatewayProvider);
  final profileRepository = ref.watch(profileRepositoryProvider);
  final repo = SupabaseAuthRepository(
    db: db,
    gateway: gateway,
    profileRepository: profileRepository,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// Cờ theo dõi trạng thái đang chờ callback Google OAuth (bảo vệ Android Custom Tabs).
class OAuthInProgressNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setInProgress(bool value) {
    state = value;
  }
}

final oauthInProgressProvider =
    NotifierProvider<OAuthInProgressNotifier, bool>(
  OAuthInProgressNotifier.new,
);

/// Thông báo sự kiện xác thực một lần (hủy Google OAuth, liên kết hết hạn).
class AuthCallbackNotice {
  const AuthCallbackNotice({
    required this.message,
    required this.isError,
    this.isExpiredLink = false,
  });

  final String message;
  final bool isError;
  final bool isExpiredLink;
}

class AuthNoticeNotifier extends Notifier<AuthCallbackNotice?> {
  @override
  AuthCallbackNotice? build() => null;

  void emit(AuthCallbackNotice notice) {
    state = notice;
  }

  void clear() {
    state = null;
  }
}

final authNoticeProvider =
    NotifierProvider<AuthNoticeNotifier, AuthCallbackNotice?>(
  AuthNoticeNotifier.new,
);

/// Controller nguồn chân lý cho [AuthSession] toàn ứng dụng.
class AuthSessionController extends Notifier<AuthSession> {
  static const Duration oauthResumeGraceWindow = Duration(milliseconds: 1500);

  StreamSubscription<AuthSession>? _sessionSub;
  StreamSubscription<AppException>? _errorSub;
  Timer? _oauthGraceTimer;
  bool _initialized = false;
  bool _disposed = false;

  @override
  AuthSession build() {
    _disposed = false;
    _initialized = false;
    ref.onDispose(() {
      _disposed = true;
      _sessionSub?.cancel();
      _errorSub?.cancel();
      _oauthGraceTimer?.cancel();
    });

    Future.microtask(_initialize);
    return const AuthSession.initializing();
  }

  Future<void> _initialize() async {
    if (_disposed || _initialized) return;
    _initialized = true;

    final repo = ref.read(authRepositoryProvider);
    _sessionSub = repo.watchSession().listen((session) {
      if (_disposed) return;
      if (session.isAuthenticated) {
        _oauthGraceTimer?.cancel();
        ref.read(oauthInProgressProvider.notifier).setInProgress(false);
      }
      state = session;
    });

    _errorSub = repo.watchCallbackErrors().listen((error) {
      if (_disposed) return;
      _oauthGraceTimer?.cancel();
      ref.read(oauthInProgressProvider.notifier).setInProgress(false);
      final lower = error.message.toLowerCase();
      ref.read(authNoticeProvider.notifier).emit(
            AuthCallbackNotice(
              message: error.message,
              isError: true,
              isExpiredLink: lower.contains('hết hạn'),
            ),
          );
    });

    final initial = await repo.loadInitialSession();
    if (!_disposed) {
      state = initial;
    }
  }

  Future<Result<AuthSession>> enterGuestMode() async {
    final result = await ref.read(authRepositoryProvider).enterGuestMode();
    if (!_disposed && result is Success<AuthSession>) {
      state = result.data;
    }
    return result;
  }

  Future<Result<AuthSession>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final result = await ref.read(authRepositoryProvider).signInWithEmail(
          email: email,
          password: password,
        );
    if (!_disposed && result is Success<AuthSession>) {
      state = result.data;
    }
    return result;
  }

  Future<Result<AuthSignUpOutcome>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final result = await ref.read(authRepositoryProvider).signUpWithEmail(
          email: email,
          password: password,
          displayName: displayName,
        );
    if (!_disposed &&
        result is Success<AuthSignUpOutcome> &&
        result.data.session != null) {
      state = result.data.session!;
    }
    return result;
  }

  Future<Result<void>> resendVerificationEmail(String email) {
    return ref.read(authRepositoryProvider).resendVerificationEmail(email);
  }

  Future<Result<void>> sendPasswordResetEmail(String email) {
    return ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
  }

  Future<Result<void>> updatePassword(String newPassword) async {
    final result =
        await ref.read(authRepositoryProvider).updatePassword(newPassword);
    if (!_disposed && result.isSuccess && state.isPasswordRecovery) {
      state = state.copyWith(isPasswordRecovery: false);
    }
    return result;
  }

  Future<Result<void>> startGoogleOAuth() async {
    _oauthGraceTimer?.cancel();
    ref.read(authNoticeProvider.notifier).clear();
    ref.read(oauthInProgressProvider.notifier).setInProgress(true);

    final result = await ref.read(authRepositoryProvider).startGoogleOAuth();
    if (result.isFailure && !_disposed) {
      ref.read(oauthInProgressProvider.notifier).setInProgress(false);
    }
    return result;
  }

  /// Được gọi khi app quay lại tiền cảnh; nếu quá cửa sổ ân hạn 1500ms mà chưa nhận session
  /// từ Custom Tabs, tự tắt trạng thái chờ và thông báo người dùng đã hủy đăng nhập Google.
  void handleAppResumed({Duration graceWindow = oauthResumeGraceWindow}) {
    if (_disposed) return;
    final inProgress = ref.read(oauthInProgressProvider);
    if (!inProgress) return;

    _oauthGraceTimer?.cancel();
    _oauthGraceTimer = Timer(graceWindow, () {
      if (_disposed) return;
      final stillInProgress = ref.read(oauthInProgressProvider);
      if (stillInProgress && !state.isAuthenticated) {
        ref.read(oauthInProgressProvider.notifier).setInProgress(false);
        ref.read(authNoticeProvider.notifier).emit(
              const AuthCallbackNotice(
                message: 'Bạn đã hủy đăng nhập bằng Google.',
                isError: false,
              ),
            );
      }
    });
  }

  /// Điều phối 3 lựa chọn đăng xuất; nhận callback đồng bộ từ UI để tránh circular dependency.
  Future<Result<void>> signOut({
    SignOutChoice choice = SignOutChoice.discardAndSignOut,
    Future<Result<void>> Function()? onSyncBeforeSignOut,
  }) async {
    switch (choice) {
      case SignOutChoice.cancel:
        return const Result.success(null);
      case SignOutChoice.syncAndSignOut:
        if (onSyncBeforeSignOut != null) {
          final syncResult = await onSyncBeforeSignOut();
          if (syncResult.isFailure) {
            return syncResult;
          }
        }
      case SignOutChoice.discardAndSignOut:
        break;
    }

    final result = await ref.read(authRepositoryProvider).signOut();
    if (result.isSuccess && !_disposed) {
      _oauthGraceTimer?.cancel();
      ref.read(oauthInProgressProvider.notifier).setInProgress(false);
      state = const AuthSession.unauthenticated();
    }
    return result;
  }
}

final authSessionProvider =
    NotifierProvider<AuthSessionController, AuthSession>(
  AuthSessionController.new,
);

/// Trả về `userId` khi đã đăng nhập, hoặc `null` ở chế độ Guest / chưa đăng nhập.
final currentUserIdProvider = Provider<String?>((ref) {
  final session = ref.watch(authSessionProvider);
  return session.status == AuthStatus.authenticated ? session.userId : null;
});

/// Theo dõi hồ sơ cá nhân theo [currentUserIdProvider]; short-circuit ở Guest mode.
final userProfileProvider = StreamProvider<UserProfileModel?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value(null);
  }
  return ref.watch(profileRepositoryProvider).watchProfile(userId);
});

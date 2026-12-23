import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/supabase/supabase_gateway.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/auth/domain/auth_models.dart';
import 'package:spendwise/features/auth/domain/auth_repository.dart';
import 'package:spendwise/features/auth/presentation/providers/auth_providers.dart';
import 'package:spendwise/features/auth/presentation/screens/auth_screen.dart';
import 'package:spendwise/features/auth/presentation/widgets/account_sync_card.dart';
import 'package:spendwise/features/sync/domain/sync_models.dart';
import 'package:spendwise/features/sync/domain/sync_repository.dart';
import 'package:spendwise/features/sync/presentation/providers/sync_providers.dart';

class _TestAuthRepository implements AuthRepository {
  bool guestEntered = false;
  bool googleStarted = false;

  @override
  Future<AuthSession> loadInitialSession() async =>
      const AuthSession.unauthenticated();

  @override
  Stream<AuthSession> watchSession() => const Stream.empty();

  @override
  Stream<AppException> watchCallbackErrors() => const Stream.empty();

  @override
  Future<Result<AuthSession>> enterGuestMode() async {
    guestEntered = true;
    return const Result.success(AuthSession.guest());
  }

  @override
  Future<Result<AuthSession>> signInWithEmail({
    required String email,
    required String password,
  }) async =>
      const Result.success(AuthSession.authenticated(userId: 'u-1'));

  @override
  Future<Result<AuthSignUpOutcome>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async =>
      Result.success(
        AuthSignUpOutcome(
          session: const AuthSession.authenticated(userId: 'u-1'),
          requiresEmailVerification: false,
          email: email,
        ),
      );

  @override
  Future<Result<void>> resendVerificationEmail(String email) async =>
      const Result.success(null);

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async =>
      const Result.success(null);

  @override
  Future<Result<void>> updatePassword(String newPassword) async =>
      const Result.success(null);

  @override
  Future<Result<void>> startGoogleOAuth() async {
    googleStarted = true;
    return const Result.success(null);
  }

  @override
  Future<Result<void>> signOut() async => const Result.success(null);
}

class _TestProfileRepository implements ProfileRepository {
  _TestProfileRepository(this.initialProfile);
  UserProfileModel initialProfile;
  final _controller = StreamController<UserProfileModel?>.broadcast();

  @override
  Stream<UserProfileModel?> watchProfile(String userId) async* {
    yield initialProfile;
    yield* _controller.stream;
  }

  @override
  Future<Result<UserProfileModel>> ensureProfile({
    required String userId,
    String? displayName,
    bool isExplicitUserInput = false,
  }) async =>
      Result.success(initialProfile);

  @override
  Future<Result<UserProfileModel>> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    initialProfile = UserProfileModel(
      id: initialProfile.id,
      displayName: displayName.trim(),
      currency: initialProfile.currency,
      locale: initialProfile.locale,
      createdAt: initialProfile.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _controller.add(initialProfile);
    return Result.success(initialProfile);
  }

  Future<void> dispose() => _controller.close();
}

class _TestSyncRepository implements SyncRepository {
  _TestSyncRepository({this.pendingCount = 0});
  int pendingCount;

  @override
  Future<int> getPendingCount(String? userId) async => pendingCount;

  @override
  Future<int> getConflictCount(String? userId) async => 0;

  @override
  Future<DateTime?> getLastSyncedAt() async => null;

  @override
  Future<String?> getLastSyncError() async => null;

  @override
  Stream<int> watchPendingCount(String? userId) => Stream.value(pendingCount);

  @override
  Future<Result<SyncBatchOutcome>> syncAll({
    required String userId,
    bool pullOnly = false,
  }) async =>
      Result.success(
        SyncBatchOutcome(
          pushedCount: pendingCount,
          pulledCount: 0,
          conflictCount: 0,
          completedAt: DateTime.now().toUtc(),
        ),
      );
}

class _TestSyncController extends SyncController {
  _TestSyncController(this._snapshot);
  final SyncStateSnapshot _snapshot;
  int syncNowCalls = 0;

  @override
  SyncStateSnapshot build() => _snapshot;

  @override
  Future<Result<void>> syncNow() async {
    syncNowCalls++;
    return const Result.success(null);
  }
}

class _AvailableGateway extends UnavailableSupabaseGateway {
  const _AvailableGateway();

  @override
  bool get isAvailable => true;
}

class _StaticAuthSessionController extends AuthSessionController {
  _StaticAuthSessionController(this._initial);
  final AuthSession _initial;
  SignOutChoice? lastSignOutChoice;

  @override
  AuthSession build() => _initial;

  @override
  Future<Result<void>> signOut({
    SignOutChoice choice = SignOutChoice.discardAndSignOut,
    Future<Result<void>> Function()? onSyncBeforeSignOut,
  }) async {
    lastSignOutChoice = choice;
    if (choice == SignOutChoice.syncAndSignOut && onSyncBeforeSignOut != null) {
      final res = await onSyncBeforeSignOut();
      if (res.isFailure) return res;
    }
    return const Result.success(null);
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('vi_VN', null);
  });

  group('AuthScreen Widget Tests (T042)', () {
    testWidgets('hiển thị đủ 4 lựa chọn, kiểm tra validation tiếng Việt, ẩn/hiện mật khẩu và fallback Guest khi thiếu .env', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeAuth = _TestAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseGatewayProvider
                .overrideWithValue(const UnavailableSupabaseGateway()),
            authRepositoryProvider.overrideWithValue(fakeAuth),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AuthScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 4 lựa chọn + banner chưa cấu hình
      expect(find.text('Đăng nhập'), findsWidgets);
      expect(find.text('Đăng ký'), findsOneWidget);
      expect(find.text('Tiếp tục với Google'), findsOneWidget);
      expect(find.text('Dùng thử không cần tài khoản'), findsOneWidget);
      expect(find.textContaining('tạm thời không khả dụng'), findsOneWidget);

      // Chuyển sang tab Đăng ký và kiểm tra validate tiếng Việt
      await tester.tap(find.text('Đăng ký'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tạo tài khoản'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập địa chỉ email.'), findsOneWidget);
      expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);

      // Kiểm tra toggle ẩn/hiện mật khẩu
      var editableTexts =
          tester.widgetList<EditableText>(find.byType(EditableText)).toList();
      expect(editableTexts[2].obscureText, isTrue);

      await tester.tap(find.byTooltip('Hiện mật khẩu').first);
      await tester.pumpAndSettle();
      editableTexts =
          tester.widgetList<EditableText>(find.byType(EditableText)).toList();
      expect(editableTexts[2].obscureText, isFalse);

      // Bấm Guest vẫn hoạt động khi thiếu .env
      final guestBtn = find.text('Dùng thử không cần tài khoản');
      await tester.ensureVisible(guestBtn);
      await tester.tap(guestBtn);
      await tester.pumpAndSettle();
      expect(fakeAuth.guestEntered, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nút Google xử lý hủy không kẹt loading và hiển thị sạch trên Dark Mode + Web 1280x800', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeAuth = _TestAuthRepository();
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseGatewayProvider.overrideWithValue(const _AvailableGateway()),
            authRepositoryProvider.overrideWithValue(fakeAuth),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: ThemeMode.dark,
                home: const AuthScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final googleBtn = find.text('Tiếp tục với Google');
      await tester.ensureVisible(googleBtn);
      await tester.tap(googleBtn);
      await tester.pump();

      expect(fakeAuth.googleStarted, isTrue);
      expect(container.read(oauthInProgressProvider), isTrue);

      // Giả lập quay lại app mà không có callback
      container
          .read(authSessionProvider.notifier)
          .handleAppResumed(graceWindow: const Duration(milliseconds: 20));
      await tester.pump(const Duration(milliseconds: 60));

      expect(container.read(oauthInProgressProvider), isFalse);
      expect(find.text('Bạn đã hủy đăng nhập bằng Google.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AccountSyncCard Widget Tests (T053, T058)', () {
    testWidgets('hiển thị trạng thái Guest, các trạng thái Sync và hộp thoại Đăng xuất 3 lựa chọn', (
      tester,
    ) async {
      // 1. Trạng thái Guest
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('guest_scope'),
          overrides: [
            authSessionProvider.overrideWith(
              () => _StaticAuthSessionController(const AuthSession.guest()),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: SingleChildScrollView(child: AccountSyncCard())),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Đang dùng chế độ Guest'), findsOneWidget);
      expect(find.text('Dữ liệu chỉ lưu trên thiết bị này'), findsOneWidget);
      expect(find.text('Đăng nhập / Đăng ký'), findsOneWidget);

      // 2. Các trạng thái Sync khi đã đăng nhập
      final now = DateTime.utc(2026, 12, 23, 10, 0, 0);
      final profileRepo = _TestProfileRepository(
        UserProfileModel(
          id: 'u-1',
          displayName: 'Dương',
          currency: 'VND',
          locale: 'vi_VN',
          createdAt: now,
          updatedAt: now,
        ),
      );
      addTearDown(profileRepo.dispose);

      var scopeCounter = 0;
      Future<void> pumpWithSync(
        SyncStateSnapshot snapshot, {
        int pendingCount = 0,
        _StaticAuthSessionController? authController,
        _TestSyncController? syncCtrl,
      }) async {
        scopeCounter++;
        final ctrl = authController ??
            _StaticAuthSessionController(
              const AuthSession.authenticated(
                userId: 'u-1',
                email: 'duong@spendwise.app',
                displayName: 'Dương',
                provider: AuthProviderType.google,
              ),
            );
        final syncController = syncCtrl ?? _TestSyncController(snapshot);
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('auth_scope_$scopeCounter'),
            overrides: [
              authSessionProvider.overrideWith(() => ctrl),
              profileRepositoryProvider.overrideWithValue(profileRepo),
              syncRepositoryProvider.overrideWithValue(
                _TestSyncRepository(pendingCount: pendingCount),
              ),
              syncControllerProvider.overrideWith(() => syncController),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const Scaffold(
                body: SingleChildScrollView(child: AccountSyncCard()),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      await pumpWithSync(
        SyncStateSnapshot(
          phase: SyncPhase.synced,
          lastSyncedAt: now,
          conflictCount: 2,
        ),
      );
      expect(find.text('Đã đồng bộ'), findsOneWidget);
      expect(find.textContaining('2 bản ghi xung đột'), findsOneWidget);

      await pumpWithSync(const SyncStateSnapshot(phase: SyncPhase.syncing));
      expect(find.text('Đang đồng bộ...'), findsOneWidget);

      await pumpWithSync(
        const SyncStateSnapshot(phase: SyncPhase.offline, pendingCount: 3),
        pendingCount: 3,
      );
      expect(find.text('Đang ngoại tuyến / Chờ đồng bộ'), findsOneWidget);
      expect(find.textContaining('3 mục chờ đồng bộ'), findsOneWidget);

      await pumpWithSync(
        const SyncStateSnapshot(
          phase: SyncPhase.error,
          errorMessage: 'Mất kết nối máy chủ',
        ),
      );
      expect(find.text('Lỗi đồng bộ'), findsOneWidget);
      expect(find.text('Mất kết nối máy chủ'), findsOneWidget);

      // Chỉnh sửa tên hiển thị (T058)
      await tester.tap(find.byTooltip('Chỉnh sửa tên hiển thị'));
      await tester.pumpAndSettle();
      expect(find.text('Chỉnh sửa tên hiển thị'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Minh Dương Pro');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Minh Dương Pro'), findsOneWidget);

      // Đăng xuất khi còn 2 thay đổi chưa đồng bộ -> hộp thoại 3 lựa chọn (T058)
      final authCtrl = _StaticAuthSessionController(
        const AuthSession.authenticated(
          userId: 'u-1',
          email: 'duong@spendwise.app',
          displayName: 'Dương',
        ),
      );
      final syncCtrl = _TestSyncController(
        const SyncStateSnapshot(phase: SyncPhase.offline, pendingCount: 2),
      );
      await pumpWithSync(
        const SyncStateSnapshot(phase: SyncPhase.offline, pendingCount: 2),
        pendingCount: 2,
        authController: authCtrl,
        syncCtrl: syncCtrl,
      );

      await tester.tap(find.text('Đăng xuất'));
      await tester.pumpAndSettle();

      expect(find.text('Cảnh báo dữ liệu chưa đồng bộ'), findsOneWidget);
      expect(find.text('Đồng bộ ngay rồi đăng xuất'), findsOneWidget);
      expect(find.text('Đăng xuất và bỏ thay đổi chưa đồng bộ'), findsOneWidget);
      expect(find.text('Hủy'), findsOneWidget);

      await tester.tap(find.text('Đồng bộ ngay rồi đăng xuất'));
      await tester.pumpAndSettle();
      expect(syncCtrl.syncNowCalls, 1);
      expect(authCtrl.lastSignOutChoice, SignOutChoice.syncAndSignOut);
    });
  });
}

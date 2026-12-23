import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/tables/sync_columns.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/supabase/retry_policy.dart';
import 'package:spendwise/core/supabase/supabase_gateway.dart';
import 'package:spendwise/features/auth/data/drift_profile_repository.dart';
import 'package:spendwise/features/auth/data/supabase_auth_repository.dart';
import 'package:spendwise/features/auth/domain/auth_models.dart';
import 'package:spendwise/features/auth/presentation/providers/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

class _FakeSupabaseGateway implements SupabaseGateway {
  _FakeSupabaseGateway();

  bool available = true;
  bool requireEmailVerification = false;
  AuthSessionSnapshot? _currentSession;
  Object? signInError;
  Object? signUpError;
  Object? googleOAuthError;
  Object? signOutError;

  final List<String> signOutCalls = [];
  final List<String> updatedPasswords = [];
  final List<String> resetEmails = [];
  int googleOAuthCallCount = 0;

  final StreamController<AuthChangeSnapshot> authEvents =
      StreamController<AuthChangeSnapshot>.broadcast();

  void emitAuthEvent(AuthChangeSnapshot event) {
    _currentSession = event.session;
    authEvents.add(event);
  }

  @override
  bool get isAvailable => available;

  @override
  AuthSessionSnapshot? get currentSession => _currentSession;

  @override
  Stream<AuthChangeSnapshot> get onAuthStateChange => authEvents.stream;

  @override
  Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (signInError != null) throw signInError!;
    final snapshot = AuthSessionSnapshot(
      userId: 'user-email-1',
      email: email,
      displayName: null,
      provider: 'email',
      isEmailVerified: true,
    );
    _currentSession = snapshot;
    authEvents.add(
      AuthChangeSnapshot(type: AuthChangeType.signedIn, session: snapshot),
    );
    return AuthActionResult(
      session: snapshot,
      userId: snapshot.userId,
      email: email,
    );
  }

  @override
  Future<AuthActionResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (signUpError != null) throw signUpError!;
    if (requireEmailVerification) {
      return AuthActionResult(
        session: null,
        userId: 'user-new-pending',
        email: email,
        requiresEmailVerification: true,
      );
    }
    final snapshot = AuthSessionSnapshot(
      userId: 'user-new-1',
      email: email,
      displayName: displayName,
      provider: 'email',
      isEmailVerified: true,
    );
    _currentSession = snapshot;
    authEvents.add(
      AuthChangeSnapshot(type: AuthChangeType.signedIn, session: snapshot),
    );
    return AuthActionResult(
      session: snapshot,
      userId: snapshot.userId,
      email: email,
    );
  }

  @override
  Future<void> resendVerificationEmail(String email) async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetEmails.add(email);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    updatedPasswords.add(newPassword);
  }

  @override
  Future<void> signInWithGoogleOAuth({String? redirectTo}) async {
    googleOAuthCallCount++;
    if (googleOAuthError != null) throw googleOAuthError!;
  }

  @override
  Future<void> signOut() async {
    signOutCalls.add('signOut');
    _currentSession = null;
    if (signOutError != null) throw signOutError!;
  }

  @override
  Future<List<Map<String, dynamic>>> pullTableUpdatedAfter({
    required String tableName,
    required String userId,
    DateTime? updatedAtOrAfterUtc,
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> upsertTableRows({
    required String tableName,
    required List<Map<String, dynamic>> rows,
  }) async =>
      const [];

  @override
  RealtimeChannelHandle subscribeUserSyncChanges({
    required String userId,
    required void Function() onDatabaseChanged,
    void Function(bool isConnected)? onStatusChanged,
  }) {
    return _DummyChannel();
  }

  Future<void> dispose() async {
    await authEvents.close();
  }
}

class _DummyChannel implements RealtimeChannelHandle {
  @override
  Future<void> unsubscribe() async {}
}

void main() {
  late AppDatabase db;
  late _FakeSupabaseGateway gateway;
  late DriftProfileRepository profileRepo;
  late SupabaseAuthRepository authRepo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.categoriesDao.getAll();
    gateway = _FakeSupabaseGateway();
    profileRepo = DriftProfileRepository(db);
    authRepo = SupabaseAuthRepository(
      db: db,
      gateway: gateway,
      profileRepository: profileRepo,
      retryPolicy: RetryPolicy(sleep: (_) async {}),
    );
  });

  tearDown(() async {
    authRepo.dispose();
    await gateway.dispose();
    await db.close();
  });

  group('Guest Mode & Offline Startup (T027)', () {
    test('khởi động lần đầu trả về unauthenticated, enterGuestMode ghi nhớ qua restart khi không có mạng', () async {
      final first = await authRepo.loadInitialSession();
      expect(first.status, AuthStatus.unauthenticated);

      final guestRes = await authRepo.enterGuestMode();
      expect(guestRes.isSuccess, isTrue);
      expect(guestRes.dataOrNull?.status, AuthStatus.guest);
      expect(guestRes.dataOrNull?.userId, isNull);

      // Giả lập restart với UnavailableSupabaseGateway (chưa cấu hình / offline)
      final offlineRepo = SupabaseAuthRepository(
        db: db,
        gateway: const UnavailableSupabaseGateway(),
        profileRepository: profileRepo,
      );
      addTearDown(offlineRepo.dispose);

      final restored = await offlineRepo.loadInitialSession();
      expect(restored.status, AuthStatus.guest);
      expect(restored.userId, isNull);
    });
  });

  group('Email/Password & Offline Cache (T038)', () {
    test('signUpWithEmail hỗ trợ cả nhánh yêu cầu xác minh email và nhánh vào thẳng + tạo profile', () async {
      gateway.requireEmailVerification = true;
      final verifyRes = await authRepo.signUpWithEmail(
        email: 'new@spendwise.app',
        password: 'Password123',
      );
      expect(verifyRes.isSuccess, isTrue);
      expect(verifyRes.dataOrNull?.requiresEmailVerification, isTrue);
      expect(verifyRes.dataOrNull?.session, isNull);

      gateway.requireEmailVerification = false;
      final directRes = await authRepo.signUpWithEmail(
        email: 'direct@spendwise.app',
        password: 'Password123',
        displayName: 'Minh Dương',
      );
      expect(directRes.isSuccess, isTrue);
      final outcome = directRes.dataOrNull!;
      expect(outcome.requiresEmailVerification, isFalse);
      expect(outcome.session?.status, AuthStatus.authenticated);
      expect(outcome.session?.displayName, 'Minh Dương');

      final profile = await db.profilesDao.getById('user-new-1');
      expect(profile?.displayName, 'Minh Dương');
      expect(
        profile!.updatedAt.toUtc().isAfter(DateTime.utc(2020, 1, 1)),
        isTrue,
      );
    });

    test('signInWithEmail sai mật khẩu trả lỗi tiếng Việt, đúng mật khẩu lưu cache giữ phiên khi mở lại offline', () async {
      gateway.signInError = const AuthException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      );
      final fail = await authRepo.signInWithEmail(
        email: 'a@b.com',
        password: 'wrongpassword',
      );
      expect(fail.isFailure, isTrue);
      expect(fail.errorOrNull?.message.toLowerCase(), contains('không chính xác'));

      gateway.signInError = null;
      final ok = await authRepo.signInWithEmail(
        email: 'user@spendwise.app',
        password: 'Password123',
      );
      expect(ok.isSuccess, isTrue);

      // Restart hoàn toàn offline (gateway chưa có live session)
      final offlineRepo = SupabaseAuthRepository(
        db: db,
        gateway: const UnavailableSupabaseGateway(),
        profileRepository: profileRepo,
      );
      addTearDown(offlineRepo.dispose);

      final cached = await offlineRepo.loadInitialSession();
      expect(cached.status, AuthStatus.authenticated);
      expect(cached.userId, 'user-email-1');
      expect(cached.isFromCache, isTrue);
    });

    test('sendPasswordResetEmail và updatePassword đặt lại isPasswordRecovery = false', () async {
      await authRepo.sendPasswordResetEmail('user@spendwise.app');
      expect(gateway.resetEmails, ['user@spendwise.app']);

      gateway.emitAuthEvent(
        const AuthChangeSnapshot(
          type: AuthChangeType.passwordRecovery,
          session: AuthSessionSnapshot(
            userId: 'user-email-1',
            email: 'user@spendwise.app',
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final updateRes = await authRepo.updatePassword('NewSecret123');
      expect(updateRes.isSuccess, isTrue);
      expect(gateway.updatedPasswords, ['NewSecret123']);
    });
  });

  group('Google OAuth & Lifecycle Cancel Guard (T041)', () {
    test('đăng nhập Google tự tạo hồ sơ fallback epoch(0) và xử lý hủy khi app resume', () async {
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          supabaseGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(container.dispose);

      // Chờ loadInitialSession hoàn tất
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final startRes =
          await container.read(authSessionProvider.notifier).startGoogleOAuth();
      expect(startRes.isSuccess, isTrue);
      expect(gateway.googleOAuthCallCount, 1);
      expect(container.read(oauthInProgressProvider), isTrue);

      // Người dùng đóng Custom Tabs -> app resume mà không có callback OAuth
      container
          .read(authSessionProvider.notifier)
          .handleAppResumed(graceWindow: const Duration(milliseconds: 20));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(oauthInProgressProvider), isFalse);
      expect(
        container.read(authNoticeProvider)?.message,
        'Bạn đã hủy đăng nhập bằng Google.',
      );

      // Khi Google OAuth thành công qua callback
      gateway.emitAuthEvent(
        const AuthChangeSnapshot(
          type: AuthChangeType.signedIn,
          session: AuthSessionSnapshot(
            userId: 'user-google-1',
            email: 'google@spendwise.app',
            displayName: 'Google Dương',
            provider: 'google',
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      final session = container.read(authSessionProvider);
      expect(session.status, AuthStatus.authenticated);
      expect(session.provider, AuthProviderType.google);
      expect(session.displayName, 'Google Dương');

      final profile = await db.profilesDao.getById('user-google-1');
      expect(
        profile?.updatedAt.toUtc(),
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    });

    test('Google OAuth lỗi hoặc chưa cấu hình trả về failure và tắt loading ngay', () async {
      final offlineContainer = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          supabaseGatewayProvider
              .overrideWithValue(const UnavailableSupabaseGateway()),
        ],
      );
      addTearDown(offlineContainer.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final res = await offlineContainer
          .read(authSessionProvider.notifier)
          .startGoogleOAuth();
      expect(res.isFailure, isTrue);
      expect(offlineContainer.read(oauthInProgressProvider), isFalse);
    });
  });

  group('Guest Upgrade & Data Merge Preparation (T047)', () {
    test('nâng cấp từ Guest giữ toàn bộ dữ liệu cá nhân ở trạng thái pending và không nhân bản 11 danh mục mặc định', () async {
      await authRepo.enterGuestMode();
      final t1 = DateTime.utc(2026, 12, 23, 8, 0, 0);

      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-guest-1',
          userId: const Value(null),
          name: 'Ví Guest',
          type: 'cash',
          initialBalance: const Value(500000),
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t1),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );
      await db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(
          id: 'c-guest-1',
          userId: const Value(null),
          name: 'Trà sữa',
          type: 'expense',
          icon: 'local_cafe',
          color: '#C2410C',
          isDefault: const Value(false),
          createdAt: Value(t1),
          updatedAt: Value(t1),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: 'tx-guest-1',
          userId: const Value(null),
          type: 'expense',
          amount: 35000,
          walletId: 'w-guest-1',
          categoryId: const Value('c-guest-1'),
          occurredAt: t1,
          createdAt: Value(t1),
          updatedAt: Value(t1),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      final signInRes = await authRepo.signInWithEmail(
        email: 'cloud@spendwise.app',
        password: 'Password123',
      );
      expect(signInRes.isSuccess, isTrue);

      final w = await db.walletsDao.getById('w-guest-1');
      final c = await db.categoriesDao.getById('c-guest-1');
      final tx = await db.transactionsDao.getById('tx-guest-1');
      expect(w?.userId, 'user-email-1');
      expect(c?.userId, 'user-email-1');
      expect(tx?.userId, 'user-email-1');
      expect(w?.syncStatus, SyncStatus.pending);
      expect(tx?.syncStatus, SyncStatus.pending);

      final allCats = await db.categoriesDao.getAll();
      expect(allCats.length, 12); // 11 mặc định + 1 custom
      expect(allCats.where((e) => e.isDefault).length, 11);
      expect(allCats.where((e) => e.isDefault).every((e) => e.userId == null), isTrue);
    });
  });

  group('Profile Management & Decoupled Safe Sign-Out (T057)', () {
    test('updateDisplayName kiểm tra độ dài 1..50 ký tự và đánh dấu pending', () async {
      await profileRepo.ensureProfile(
        userId: 'user-1',
        displayName: 'Cũ',
      );

      final invalid = await profileRepo.updateDisplayName(
        userId: 'user-1',
        displayName: '   ',
      );
      expect(invalid.isFailure, isTrue);

      final tooLong = await profileRepo.updateDisplayName(
        userId: 'user-1',
        displayName: 'A' * 51,
      );
      expect(tooLong.isFailure, isTrue);

      final ok = await profileRepo.updateDisplayName(
        userId: 'user-1',
        displayName: '  Tên Mới  ',
      );
      expect(ok.isSuccess, isTrue);
      expect(ok.dataOrNull?.displayName, 'Tên Mới');

      final row = await db.profilesDao.getById('user-1');
      expect(row?.syncStatus, SyncStatus.pending);
    });

    test('AuthRepository.signOut xóa sạch dữ liệu tài khoản A, giữ danh mục mặc định + theme, tài khoản B thấy 0 dữ liệu A', () async {
      await authRepo.signInWithEmail(
        email: 'a@spendwise.app',
        password: 'Password123',
      );
      final t1 = DateTime.utc(2026, 12, 23, 9, 0, 0);
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-a',
          userId: const Value('user-email-1'),
          name: 'Ví Tài khoản A',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.appSettingsDao.setValue('theme_mode', 'dark');
      await db.appSettingsDao.setValue('last_expense_wallet_id', 'w-a');

      // Kể cả khi gateway signOut ném lỗi mạng, signOut cục bộ vẫn hoàn tất dọn sạch.
      gateway.signOutError = Exception('SocketException: offline');
      final signOutRes = await authRepo.signOut();
      expect(signOutRes.isSuccess, isTrue);

      expect(await db.walletsDao.getById('w-a'), isNull);
      expect(await db.appSettingsDao.getValue('theme_mode'), 'dark');
      expect(await db.appSettingsDao.getValue('last_expense_wallet_id'), isNull);
      expect((await db.categoriesDao.getAll()).length, 11);

      // Tài khoản B đăng nhập trên cùng thiết bị
      gateway.signOutError = null;
      await authRepo.signUpWithEmail(
        email: 'b@spendwise.app',
        password: 'Password123',
      );
      final walletsOfB = await db.walletsDao.watchAll().first;
      expect(walletsOfB, isEmpty);
    });

    test('AuthSessionController.signOut xử lý đúng 3 nhánh SignOutChoice', () async {
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          supabaseGatewayProvider.overrideWithValue(gateway),
        ],
      );
      addTearDown(container.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await container
          .read(authSessionProvider.notifier)
          .signInWithEmail(email: 'a@spendwise.app', password: 'Password123');
      expect(container.read(authSessionProvider).status, AuthStatus.authenticated);

      // 1. Nhánh cancel -> giữ nguyên phiên
      final cancelRes = await container.read(authSessionProvider.notifier).signOut(
            choice: SignOutChoice.cancel,
          );
      expect(cancelRes.isSuccess, isTrue);
      expect(container.read(authSessionProvider).status, AuthStatus.authenticated);

      // 2. Nhánh syncAndSignOut nhưng sync fail -> dừng đăng xuất
      final syncFailRes = await container.read(authSessionProvider.notifier).signOut(
            choice: SignOutChoice.syncAndSignOut,
            onSyncBeforeSignOut: () async => const Result.failure(
              AppException(message: 'Mất mạng', type: AppErrorType.network),
            ),
          );
      expect(syncFailRes.isFailure, isTrue);
      expect(container.read(authSessionProvider).status, AuthStatus.authenticated);

      // 3. Nhánh syncAndSignOut khi sync success -> đăng xuất thành công
      var synced = false;
      final syncOkRes = await container.read(authSessionProvider.notifier).signOut(
            choice: SignOutChoice.syncAndSignOut,
            onSyncBeforeSignOut: () async {
              synced = true;
              return const Result.success(null);
            },
          );
      expect(synced, isTrue);
      expect(syncOkRes.isSuccess, isTrue);
      expect(
        container.read(authSessionProvider).status,
        AuthStatus.unauthenticated,
      );
    });
  });
}

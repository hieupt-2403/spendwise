import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/tables/sync_columns.dart';
import 'package:spendwise/core/platform/network_status_service.dart';
import 'package:spendwise/core/supabase/retry_policy.dart';
import 'package:spendwise/core/supabase/supabase_gateway.dart';
import 'package:spendwise/features/auth/domain/auth_models.dart';
import 'package:spendwise/features/auth/presentation/providers/auth_providers.dart';
import 'package:spendwise/features/sync/data/supabase_sync_repository.dart';
import 'package:spendwise/features/sync/data/sync_table_mapper.dart';
import 'package:spendwise/features/sync/domain/sync_models.dart';
import 'package:spendwise/features/sync/presentation/providers/sync_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class _FakeNetworkStatus implements NetworkStatusService {
  _FakeNetworkStatus({bool initialOnline = true}) : _online = initialOnline;

  bool _online;
  final _controller = StreamController<bool>.broadcast();

  void setOnline(bool value) {
    _online = value;
    _controller.add(value);
  }

  @override
  Future<bool> isOnline() async => _online;

  @override
  Stream<bool> watchIsOnline() async* {
    yield _online;
    yield* _controller.stream.distinct();
  }

  Future<void> dispose() => _controller.close();
}

class _RealtimeHandle implements RealtimeChannelHandle {
  _RealtimeHandle(this.onUnsubscribe);
  final VoidCallback onUnsubscribe;

  @override
  Future<void> unsubscribe() async {
    onUnsubscribe();
  }
}

typedef VoidCallback = void Function();

class _MockCloudGateway implements SupabaseGateway {
  final Map<String, Map<String, Map<String, dynamic>>> tables = {
    for (final t in SyncTableMapper.syncOrder) t: {},
  };

  final List<String> pushOrderLog = [];
  final List<(String table, DateTime? since)> pullLog = [];

  DateTime serverClock = DateTime.utc(2026, 12, 23, 12, 0, 0);
  int transientPullFailuresBeforeSuccess = 0;
  String? failBatchOnceOnTable;
  String? failRowIdWithFk;
  bool simulateServerTriggerOnUpsert = true;

  void Function()? _realtimeCallback;
  int realtimeUnsubscribeCount = 0;

  void seedRemote(String tableName, Map<String, dynamic> row) {
    tables[tableName]![row['id'] as String] = Map<String, dynamic>.from(row);
  }

  void triggerRealtimeChange() {
    _realtimeCallback?.call();
  }

  @override
  bool get isAvailable => true;

  @override
  AuthSessionSnapshot? get currentSession => null;

  @override
  Stream<AuthChangeSnapshot> get onAuthStateChange => const Stream.empty();

  @override
  Future<List<Map<String, dynamic>>> pullTableUpdatedAfter({
    required String tableName,
    required String userId,
    DateTime? updatedAtOrAfterUtc,
  }) async {
    pullLog.add((tableName, updatedAtOrAfterUtc));
    if (transientPullFailuresBeforeSuccess > 0) {
      transientPullFailuresBeforeSuccess--;
      throw TimeoutException('Temporary timeout');
    }

    final rows = tables[tableName]!.values.where((row) {
      if (tableName == 'profiles') {
        if (row['id'] != userId) return false;
      } else if (tableName == 'categories') {
        if (row['user_id'] != userId || row['is_default'] == true) return false;
      } else {
        if (row['user_id'] != userId) return false;
      }

      if (updatedAtOrAfterUtc != null) {
        final rowUpdated = SyncTableMapper.parseUtcDateTime(row['updated_at']);
        return !rowUpdated.isBefore(updatedAtOrAfterUtc.toUtc());
      }
      return true;
    }).toList();

    rows.sort(
      (a, b) => SyncTableMapper.parseUtcDateTime(a['updated_at'])
          .compareTo(SyncTableMapper.parseUtcDateTime(b['updated_at'])),
    );
    return rows.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> upsertTableRows({
    required String tableName,
    required List<Map<String, dynamic>> rows,
  }) async {
    if (rows.isEmpty) return const [];
    if (failBatchOnceOnTable == tableName && rows.length > 1) {
      failBatchOnceOnTable = null;
      throw const PostgrestException(
        message: 'violates foreign key constraint',
        code: '23503',
      );
    }

    pushOrderLog.add(tableName);
    final saved = <Map<String, dynamic>>[];

    for (final raw in rows) {
      if (failRowIdWithFk != null && raw['id'] == failRowIdWithFk) {
        throw const PostgrestException(
          message: 'violates foreign key constraint',
          code: '23503',
        );
      }

      final stored = Map<String, dynamic>.from(raw);
      if (simulateServerTriggerOnUpsert) {
        stored['updated_at'] = serverClock.toIso8601String();
      }
      tables[tableName]![stored['id'] as String] = stored;
      saved.add(Map<String, dynamic>.from(stored));
    }

    return saved;
  }

  @override
  RealtimeChannelHandle subscribeUserSyncChanges({
    required String userId,
    required void Function() onDatabaseChanged,
    void Function(bool isConnected)? onStatusChanged,
  }) {
    _realtimeCallback = onDatabaseChanged;
    onStatusChanged?.call(true);
    return _RealtimeHandle(() {
      realtimeUnsubscribeCount++;
      _realtimeCallback = null;
    });
  }

  @override
  Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<AuthActionResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> resendVerificationEmail(String email) =>
      throw UnimplementedError();

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      throw UnimplementedError();

  @override
  Future<void> updatePassword(String newPassword) =>
      throw UnimplementedError();

  @override
  Future<void> signInWithGoogleOAuth({String? redirectTo}) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

class _FakeAuthSessionController extends AuthSessionController {
  @override
  AuthSession build() => const AuthSession.authenticated(
        userId: 'u-1',
        email: 'u1@spendwise.app',
        displayName: 'User 1',
      );
}

void main() {
  late AppDatabase db;
  late _MockCloudGateway cloud;
  late _FakeNetworkStatus network;
  late SupabaseSyncRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.categoriesDao.getAll();
    cloud = _MockCloudGateway();
    network = _FakeNetworkStatus(initialOnline: true);
    repo = SupabaseSyncRepository(
      db: db,
      gateway: cloud,
      networkStatus: network,
      retryPolicy: RetryPolicy(sleep: (_) async {}),
    );
  });

  tearDown(() async {
    await network.dispose();
    await db.close();
  });

  group('SupabaseSyncRepository', () {
    test('Pull-First LWW tránh trigger server set_updated_at() ghi đè bản mới hơn trên cloud', () async {
      final t1 = DateTime.utc(2026, 12, 23, 10, 0, 0);
      final t2 = DateTime.utc(2026, 12, 23, 10, 0, 10);

      // Local sửa lúc t1 (cũ hơn)
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-1',
          userId: const Value('u-1'),
          name: 'Ví Cũ Offline',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t1),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      // Cloud đã có bản sửa lúc t2 (mới hơn)
      cloud.seedRemote('wallets', {
        'id': 'w-1',
        'user_id': 'u-1',
        'name': 'Ví Mới Cloud',
        'type': 'cash',
        'initial_balance': 200000,
        'color': '#0F766E',
        'icon': 'payments',
        'is_archived': false,
        'sort_order': 0,
        'created_at': t1.toIso8601String(),
        'updated_at': t2.toIso8601String(),
        'deleted_at': null,
      });

      final res = await repo.syncAll(userId: 'u-1');
      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull?.pulledCount, 1);
      expect(res.dataOrNull?.pushedCount, 0);

      final local = await db.walletsDao.getById('w-1');
      expect(local?.name, 'Ví Mới Cloud');
      expect(cloud.tables['wallets']!['w-1']!['name'], 'Ví Mới Cloud');
    });

    test('clock skew + overlap 5s giữ server watermark chuẩn không bỏ sót bản ghi khi đồng hồ máy khách chạy nhanh', () async {
      final serverT1 = DateTime.utc(2026, 12, 23, 10, 0, 0);
      final serverT2 = DateTime.utc(2026, 12, 23, 10, 0, 2);

      cloud.seedRemote('wallets', {
        'id': 'w-1',
        'user_id': 'u-1',
        'name': 'Ví 1',
        'type': 'cash',
        'initial_balance': 0,
        'color': '#0F766E',
        'icon': 'payments',
        'is_archived': false,
        'sort_order': 0,
        'created_at': serverT1.toIso8601String(),
        'updated_at': serverT1.toIso8601String(),
        'deleted_at': null,
      });

      await repo.syncAll(userId: 'u-1');
      expect(await repo.getLastSyncedAt(), serverT1);

      // Thiết bị khác ghi thêm bản ghi ở serverT2 (vẫn gần serverT1)
      cloud.seedRemote('wallets', {
        'id': 'w-2',
        'user_id': 'u-1',
        'name': 'Ví 2',
        'type': 'bank',
        'initial_balance': 0,
        'color': '#1D4ED8',
        'icon': 'account_balance',
        'is_archived': false,
        'sort_order': 1,
        'created_at': serverT2.toIso8601String(),
        'updated_at': serverT2.toIso8601String(),
        'deleted_at': null,
      });

      cloud.pullLog.clear();
      final res2 = await repo.syncAll(userId: 'u-1');
      expect(res2.isSuccess, isTrue);

      // Kiểm tra pullSince = serverT1 - 5s
      final walletsPull = cloud.pullLog.firstWhere((e) => e.$1 == 'wallets');
      expect(walletsPull.$2, serverT1.subtract(const Duration(seconds: 5)));
      expect(await db.walletsDao.getById('w-2'), isNotNull);
      expect(await repo.getLastSyncedAt(), serverT2);
    });

    test('đăng nhập thiết bị mới dùng epoch(0) UTC không ghi đè display_name đã có trên cloud', () async {
      final epoch0 = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      await db.profilesDao.upsertLocalProfile(
        id: 'u-1',
        displayName: 'Fallback Local',
        syncStatus: SyncStatus.pending,
        updatedAtUtc: epoch0,
      );

      final cloudUpdated = DateTime.utc(2026, 12, 23, 8, 0, 0);
      cloud.seedRemote('profiles', {
        'id': 'u-1',
        'display_name': 'Minh Dương Cloud',
        'currency': 'VND',
        'locale': 'vi_VN',
        'created_at': '2026-12-20T00:00:00.000Z',
        'updated_at': cloudUpdated.toIso8601String(),
        'deleted_at': null,
      });

      final res = await repo.syncAll(userId: 'u-1');
      expect(res.isSuccess, isTrue);
      expect((await db.profilesDao.getById('u-1'))?.displayName, 'Minh Dương Cloud');
      expect(
        cloud.tables['profiles']!['u-1']!['display_name'],
        'Minh Dương Cloud',
      );
    });

    test('đẩy đủ 11 bảng theo thứ tự phụ thuộc cha -> con, hợp nhất Guest + cloud và lan truyền soft delete', () async {
      final t1 = DateTime.utc(2026, 12, 23, 9, 0, 0);

      // Cloud đã có sẵn 1 ví khác từ thiết bị B
      cloud.seedRemote('wallets', {
        'id': 'w-cloud-existing',
        'user_id': 'u-1',
        'name': 'Ví Cloud B',
        'type': 'bank',
        'initial_balance': 1000000,
        'color': '#1D4ED8',
        'icon': 'account_balance',
        'is_archived': false,
        'sort_order': 0,
        'created_at': t1.toIso8601String(),
        'updated_at': t1.toIso8601String(),
        'deleted_at': null,
      });

      // Local (từ Guest) tạo dữ liệu xuyên suốt 11 bảng (userId = null để kiểm tra claim + FK order)
      await db.profilesDao.upsertLocalProfile(
        id: 'u-1',
        displayName: 'Dương',
        syncStatus: SyncStatus.pending,
        updatedAtUtc: t1,
      );
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-local',
          userId: const Value(null),
          name: 'Ví Local',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(
          id: 'c-local',
          userId: const Value(null),
          name: 'Danh mục riêng',
          type: 'expense',
          icon: 'coffee',
          color: '#C2410C',
          isDefault: const Value(false),
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.recurringRulesDao.insertRule(
        RecurringRulesCompanion.insert(
          id: 'rr-1',
          userId: const Value(null),
          type: 'expense',
          amount: 100000,
          walletId: 'w-local',
          categoryId: 'c-local',
          frequency: 'monthly',
          startDate: t1,
          nextRunAt: t1,
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: 'tx-1',
          userId: const Value(null),
          type: 'expense',
          amount: 50000,
          walletId: 'w-local',
          categoryId: const Value('c-local'),
          occurredAt: t1,
          recurringRuleId: const Value('rr-1'),
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.budgetsDao.insertBudget(
        BudgetsCompanion.insert(
          id: 'b-1',
          userId: const Value(null),
          categoryId: 'c-local',
          amountLimit: 2000000,
          startMonth: DateTime.utc(2026, 12, 1),
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.goalsDao.insertGoal(
        SavingGoalsCompanion.insert(
          id: 'g-1',
          userId: const Value(null),
          name: 'Mua laptop',
          targetAmount: 20000000,
          icon: 'laptop',
          color: '#0F766E',
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.goalsDao.insertContribution(
        SavingGoalContributionsCompanion.insert(
          id: 'gc-1',
          userId: const Value(null),
          goalId: 'g-1',
          walletId: const Value('w-local'),
          amount: 1000000,
          contributedAt: t1,
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.splitBillsDao.insertSplitBill(
        SplitBillsCompanion.insert(
          id: 'sb-1',
          userId: const Value(null),
          title: 'Ăn tối nhóm',
          totalAmount: 500000,
          occurredAt: t1,
          transactionId: const Value('tx-1'),
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.splitBillsDao.insertParticipant(
        SplitBillParticipantsCompanion.insert(
          id: 'sbp-1',
          userId: const Value(null),
          splitBillId: 'sb-1',
          name: 'Kiên',
          shareAmount: 250000,
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.aiChatMessagesDao.insertMessage(
        AiChatMessagesCompanion.insert(
          id: 'ai-1',
          userId: const Value(null),
          role: 'user',
          content: 'Tháng này chi bao nhiêu?',
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );

      final outcomeRes = await repo.syncAll(userId: 'u-1');
      expect(outcomeRes.isSuccess, isTrue);
      expect(outcomeRes.dataOrNull?.pushedCount, 11);
      expect(cloud.pushOrderLog, SyncTableMapper.syncOrder);

      // Cả ví cloud cũ lẫn ví local đều tồn tại (hợp nhất) và 11 danh mục mặc định không bị trùng
      final activeWallets = await db.walletsDao.watchAll().first;
      expect(activeWallets.length, 2);
      expect((await db.categoriesDao.getAll()).length, 12);

      // Lan truyền xóa mềm từ remote về local
      final deleteTime = DateTime.utc(2026, 12, 23, 12, 30, 0);
      cloud.seedRemote('wallets', {
        ...cloud.tables['wallets']!['w-cloud-existing']!,
        'updated_at': deleteTime.toIso8601String(),
        'deleted_at': deleteTime.toIso8601String(),
      });
      await repo.syncAll(userId: 'u-1');
      expect(await db.walletsDao.getById('w-cloud-existing'), isNull);
    });

    test('xử lý ngoại tuyến, retry lỗi tạm thời và fallback từng dòng khi 1 bản ghi lỗi FK', () async {
      // 1. Offline
      network.setOnline(false);
      final offlineRes = await repo.syncAll(userId: 'u-1');
      expect(offlineRes.isFailure, isTrue);

      // 2. Online lại + transient timeout retry
      network.setOnline(true);
      cloud.transientPullFailuresBeforeSuccess = 2;
      final t1 = DateTime.utc(2026, 12, 23, 9, 0, 0);
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-good',
          userId: const Value('u-1'),
          name: 'Ví Tốt',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-bad',
          userId: const Value('u-1'),
          name: 'Ví Lỗi FK',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t1),
        ),
      );
      cloud.failBatchOnceOnTable = 'wallets';
      cloud.failRowIdWithFk = 'w-bad';

      final res = await repo.syncAll(userId: 'u-1');
      expect(res.isSuccess, isTrue);
      expect(res.dataOrNull?.pushedCount, 1);
      expect(res.dataOrNull?.conflictCount, 1);
      expect((await db.walletsDao.getById('w-good'))?.syncStatus, SyncStatus.synced);
      expect((await db.walletsDao.getById('w-bad'))?.syncStatus, SyncStatus.conflict);
    });
  });

  group('SyncController Realtime & Reactive Auto-Sync', () {
    test('kết nối Realtime 300ms debounce pullOnly và ngắt khi hủy', () async {
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          supabaseGatewayProvider.overrideWithValue(cloud),
          networkStatusServiceProvider.overrideWithValue(network),
          authSessionProvider.overrideWith(_FakeAuthSessionController.new),
        ],
      );

      // Khởi động SyncController
      container.read(syncControllerProvider);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(container.read(syncControllerProvider).phase, SyncPhase.synced);
      expect(container.read(syncControllerProvider).isRealtimeConnected, isTrue);

      // Giả lập sự kiện Realtime từ thiết bị thứ 2 (mới hơn watermark khởi tạo)
      final remoteTime = DateTime.now().toUtc().add(const Duration(seconds: 5));
      cloud.seedRemote('wallets', {
        'id': 'w-realtime',
        'user_id': 'u-1',
        'name': 'Ví Realtime',
        'type': 'e_wallet',
        'initial_balance': 300000,
        'color': '#0F766E',
        'icon': 'account_balance_wallet',
        'is_archived': false,
        'sort_order': 0,
        'created_at': remoteTime.toIso8601String(),
        'updated_at': remoteTime.toIso8601String(),
        'deleted_at': null,
      });

      cloud.triggerRealtimeChange();
      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(await db.walletsDao.getById('w-realtime'), isNotNull);

      container.dispose();
      expect(cloud.realtimeUnsubscribeCount, greaterThanOrEqualTo(1));
    });
  });
}

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/tables/sync_columns.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    // Kích hoạt onCreate + seed 11 danh mục mặc định.
    await db.categoriesDao.getAll();
  });

  tearDown(() async {
    await db.close();
  });

  group('ProfilesDao & SyncDao', () {
    test('claimGuestData gán user_id cho bản ghi Guest và bỏ qua 11 danh mục mặc định', () async {
      final nowUtc = DateTime.utc(2026, 12, 23, 10, 0, 0);
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-guest',
          userId: const Value(null),
          name: 'Ví Guest',
          type: 'cash',
          initialBalance: const Value(100000),
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(nowUtc),
          updatedAt: Value(nowUtc),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );
      await db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(
          id: 'c-guest',
          userId: const Value(null),
          name: 'Cà phê Guest',
          type: 'expense',
          icon: 'coffee',
          color: '#C2410C',
          isDefault: const Value(false),
          createdAt: Value(nowUtc),
          updatedAt: Value(nowUtc),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: 'tx-guest',
          userId: const Value(null),
          type: 'expense',
          amount: 45000,
          walletId: 'w-guest',
          categoryId: const Value('00000000-0000-4000-8000-000000000001'),
          occurredAt: nowUtc,
          createdAt: Value(nowUtc),
          updatedAt: Value(nowUtc),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      final claimed = await db.syncDao.claimGuestData('user-1');
      expect(claimed, 3);

      final wallet = await db.walletsDao.getById('w-guest');
      expect(wallet?.userId, 'user-1');
      expect(wallet?.syncStatus, SyncStatus.pending);

      final customCat = await db.categoriesDao.getById('c-guest');
      expect(customCat?.userId, 'user-1');

      final defaultCat = await db.categoriesDao
          .getById('00000000-0000-4000-8000-000000000001');
      expect(defaultCat?.isDefault, isTrue);
      expect(defaultCat?.userId, isNull);
    });

    test('countPendingChanges & watchPendingCount bỏ qua danh mục mặc định kể cả khi bị ẩn', () async {
      final counts = <int>[];
      final sub = db.syncDao
          .watchPendingCount(userId: 'user-1')
          .listen(counts.add);

      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Lưu trữ danh mục mặc định đặt sync_status = pending nhưng không được tính vào pending sync.
      await db.categoriesDao
          .archiveCategory('00000000-0000-4000-8000-000000000002');
      expect(await db.syncDao.countPendingChanges(userId: 'user-1'), 0);

      final nowUtc = DateTime.utc(2026, 12, 23, 10, 0, 0);
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-1',
          userId: const Value('user-1'),
          name: 'Ví chính',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(nowUtc),
          updatedAt: Value(nowUtc),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(await db.syncDao.countPendingChanges(userId: 'user-1'), 1);
      expect(counts.last, 1);

      await sub.cancel();
    });

    test('ProfilesDao epoch(0) fallback thua LWW khi pull profile mới hơn từ cloud', () async {
      final epoch0 = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      await db.profilesDao.upsertLocalProfile(
        id: 'user-1',
        displayName: 'Fallback Local',
        syncStatus: SyncStatus.pending,
        updatedAtUtc: epoch0,
      );

      final cloudUpdatedAt = DateTime.utc(2026, 12, 23, 11, 0, 0);
      final stats = await db.syncDao.applyPulledRows(
        tableName: 'profiles',
        userId: 'user-1',
        remoteRows: [
          {
            'id': 'user-1',
            'display_name': 'Tên Trên Cloud',
            'currency': 'VND',
            'locale': 'vi_VN',
            'created_at': '2026-12-20T00:00:00.000Z',
            'updated_at': cloudUpdatedAt.toIso8601String(),
            'deleted_at': null,
          },
        ],
      );

      expect(stats.appliedCount, 1);
      expect(stats.maxServerUpdatedAt, cloudUpdatedAt);
      final profile = await db.profilesDao.getById('user-1');
      expect(profile?.displayName, 'Tên Trên Cloud');
      expect(profile?.syncStatus, SyncStatus.synced);
    });

    test('applyPulledRows áp dụng LWW đúng và bảo toàn cha-con xóa mềm (Case A & Case B)', () async {
      final t1 = DateTime.utc(2026, 12, 23, 10, 0, 0);
      final t2 = DateTime.utc(2026, 12, 23, 10, 0, 5);
      final t3 = DateTime.utc(2026, 12, 23, 10, 0, 10);

      // Local wallet đang pending mới hơn remote -> local thắng.
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-lww',
          userId: const Value('user-1'),
          name: 'Tên Mới Local',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t3),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      final keepLocalStats = await db.syncDao.applyPulledRows(
        tableName: 'wallets',
        userId: 'user-1',
        remoteRows: [
          {
            'id': 'w-lww',
            'user_id': 'user-1',
            'name': 'Tên Cũ Cloud',
            'type': 'cash',
            'initial_balance': 0,
            'color': '#0F766E',
            'icon': 'payments',
            'is_archived': false,
            'sort_order': 0,
            'created_at': t1.toIso8601String(),
            'updated_at': t2.toIso8601String(),
            'deleted_at': null,
          },
        ],
      );
      expect(keepLocalStats.appliedCount, 0);
      expect((await db.walletsDao.getById('w-lww'))?.name, 'Tên Mới Local');

      // Case B: ví cha bị soft-delete trên remote thắng LWW -> giao dịch con local pending bị đánh dấu conflict.
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: 'tx-orphan-pending',
          userId: const Value('user-1'),
          type: 'expense',
          amount: 50000,
          walletId: 'w-lww',
          categoryId: const Value('00000000-0000-4000-8000-000000000001'),
          occurredAt: t1,
          createdAt: Value(t1),
          updatedAt: Value(t2),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      final t4 = DateTime.utc(2026, 12, 23, 10, 0, 20);
      final deleteParentStats = await db.syncDao.applyPulledRows(
        tableName: 'wallets',
        userId: 'user-1',
        remoteRows: [
          {
            'id': 'w-lww',
            'user_id': 'user-1',
            'name': 'Tên Mới Local',
            'type': 'cash',
            'initial_balance': 0,
            'color': '#0F766E',
            'icon': 'payments',
            'is_archived': false,
            'sort_order': 0,
            'created_at': t1.toIso8601String(),
            'updated_at': t4.toIso8601String(),
            'deleted_at': t4.toIso8601String(),
          },
        ],
      );
      expect(deleteParentStats.appliedCount, 1);
      expect(deleteParentStats.conflictCount, 1);
      final conflictTx = await db.transactionsDao.getById('tx-orphan-pending');
      expect(conflictTx?.syncStatus, SyncStatus.conflict);

      // Case A: giao dịch con active từ remote trỏ tới ví cha đã soft-delete -> không chèn bản active mồ côi.
      final caseAStats = await db.syncDao.applyPulledRows(
        tableName: 'transactions',
        userId: 'user-1',
        remoteRows: [
          {
            'id': 'tx-remote-active',
            'user_id': 'user-1',
            'type': 'expense',
            'amount': 90000,
            'wallet_id': 'w-lww',
            'to_wallet_id': null,
            'category_id': '00000000-0000-4000-8000-000000000001',
            'note': 'Mồ côi',
            'occurred_at': t2.toIso8601String(),
            'attachment_path': null,
            'source': 'manual',
            'recurring_rule_id': null,
            'created_at': t2.toIso8601String(),
            'updated_at': t4.toIso8601String(),
            'deleted_at': null,
          },
        ],
      );
      expect(caseAStats.appliedCount, 0);
      expect(caseAStats.conflictCount, 1);
      expect(await db.transactionsDao.getById('tx-remote-active'), isNull);
      expect(await db.syncDao.countConflictChanges(userId: 'user-1'), 2);
    });

    test('markRowsSynced và clearUserData dọn sạch 11 bảng con -> cha nhưng giữ danh mục mặc định và cài đặt thiết bị', () async {
      final t1 = DateTime.utc(2026, 12, 23, 9, 0, 0);
      final serverT2 = DateTime.utc(2026, 12, 23, 9, 5, 0);

      await db.profilesDao.upsertLocalProfile(
        id: 'user-1',
        displayName: 'Dương',
        syncStatus: SyncStatus.pending,
        updatedAtUtc: t1,
      );
      await db.walletsDao.insertWallet(
        WalletsCompanion.insert(
          id: 'w-1',
          userId: const Value('user-1'),
          name: 'Tiền mặt',
          type: 'cash',
          color: '#0F766E',
          icon: 'payments',
          createdAt: Value(t1),
          updatedAt: Value(t1),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );
      await db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(
          id: 'c-1',
          userId: const Value('user-1'),
          name: 'Riêng',
          type: 'expense',
          icon: 'coffee',
          color: '#C2410C',
          isDefault: const Value(false),
          createdAt: Value(t1),
          updatedAt: Value(t1),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: 'tx-1',
          userId: const Value('user-1'),
          type: 'expense',
          amount: 25000,
          walletId: 'w-1',
          categoryId: const Value('c-1'),
          occurredAt: t1,
          createdAt: Value(t1),
          updatedAt: Value(t1),
          syncStatus: const Value(SyncStatus.pending),
        ),
      );

      await db.syncDao.markRowsSynced(
        tableName: 'wallets',
        serverRows: [
          {'id': 'w-1', 'updated_at': serverT2.toIso8601String()},
        ],
        syncedAtUtc: serverT2,
      );
      final syncedWallet = await db.walletsDao.getById('w-1');
      expect(syncedWallet?.syncStatus, SyncStatus.synced);
      expect(syncedWallet?.updatedAt.toUtc(), serverT2);

      // Thiết lập app_settings: cả khóa người dùng lẫn khóa thiết bị.
      await db.appSettingsDao.setValue('auth_session_mode', 'authenticated');
      await db.appSettingsDao.setValue('auth_cached_session', '{"userId":"user-1"}');
      await db.appSettingsDao.setValue('sync_last_synced_at', serverT2.toIso8601String());
      await db.appSettingsDao.setValue('sync_last_error', 'old error');
      await db.appSettingsDao.setValue('last_expense_wallet_id', 'w-1');
      await db.appSettingsDao.setValue('theme_mode', 'dark');
      await db.appSettingsDao.setValue('pin_hash', 'hashed-pin');
      await db.appSettingsDao.setValue('biometric_enabled', 'true');
      await db.appSettingsDao.setValue('reminder_enabled', 'true');

      await db.syncDao.clearUserData();

      expect(await db.profilesDao.getById('user-1'), isNull);
      expect(await db.walletsDao.getById('w-1'), isNull);
      expect(await db.transactionsDao.getById('tx-1'), isNull);
      expect(await db.categoriesDao.getById('c-1'), isNull);

      final remainingCategories = await db.categoriesDao.getAll();
      expect(remainingCategories.length, 11);
      expect(remainingCategories.every((c) => c.isDefault), isTrue);

      expect(await db.appSettingsDao.getValue('auth_session_mode'), isNull);
      expect(await db.appSettingsDao.getValue('auth_cached_session'), isNull);
      expect(await db.appSettingsDao.getValue('sync_last_synced_at'), isNull);
      expect(await db.appSettingsDao.getValue('sync_last_error'), isNull);
      expect(await db.appSettingsDao.getValue('last_expense_wallet_id'), isNull);

      expect(await db.appSettingsDao.getValue('theme_mode'), 'dark');
      expect(await db.appSettingsDao.getValue('pin_hash'), 'hashed-pin');
      expect(await db.appSettingsDao.getValue('biometric_enabled'), 'true');
      expect(await db.appSettingsDao.getValue('reminder_enabled'), 'true');
    });
  });
}

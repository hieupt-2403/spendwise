import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/profiles_table.dart';
import '../tables/sync_columns.dart';

part 'profiles_dao.g.dart';

@DriftAccessor(tables: [Profiles])
class ProfilesDao extends DatabaseAccessor<AppDatabase>
    with _$ProfilesDaoMixin {
  ProfilesDao(super.db);

  Stream<Profile?> watchById(String id) {
    return (select(profiles)
          ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
        .watchSingleOrNull();
  }

  Future<Profile?> getById(String id) {
    return (select(profiles)
          ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
        .getSingleOrNull();
  }

  /// Tạo hoặc cập nhật hồ sơ cục bộ; truyền `updatedAtUtc = epoch(0)` cho fallback khởi tạo
  /// để tránh đè hồ sơ hiện có trên cloud khi chạy Pull-First LWW.
  Future<void> upsertLocalProfile({
    required String id,
    String? displayName,
    String currency = 'VND',
    String locale = 'vi_VN',
    SyncStatus syncStatus = SyncStatus.pending,
    DateTime? updatedAtUtc,
  }) async {
    final effectiveUpdatedAt = (updatedAtUtc ?? DateTime.now().toUtc()).toUtc();
    final existing =
        await (select(profiles)..where((p) => p.id.equals(id))).getSingleOrNull();

    await into(profiles).insertOnConflictUpdate(
      ProfilesCompanion.insert(
        id: id,
        displayName: Value(displayName),
        currency: Value(currency),
        locale: Value(locale),
        createdAt: Value(existing?.createdAt.toUtc() ?? effectiveUpdatedAt),
        updatedAt: Value(effectiveUpdatedAt),
        deletedAt: const Value(null),
        syncStatus: Value(syncStatus),
        lastSyncedAt: Value(existing?.lastSyncedAt?.toUtc()),
      ),
    );
  }

  /// Cập nhật tên hiển thị với dấu thời gian hiện tại và đánh dấu `pending` để đồng bộ.
  Future<void> updateDisplayName({
    required String id,
    required String displayName,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final existing =
        await (select(profiles)..where((p) => p.id.equals(id))).getSingleOrNull();
    if (existing == null) {
      await upsertLocalProfile(
        id: id,
        displayName: displayName,
        syncStatus: SyncStatus.pending,
        updatedAtUtc: nowUtc,
      );
      return;
    }

    await (update(profiles)..where((p) => p.id.equals(id))).write(
      ProfilesCompanion(
        displayName: Value(displayName),
        updatedAt: Value(nowUtc),
        deletedAt: const Value(null),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

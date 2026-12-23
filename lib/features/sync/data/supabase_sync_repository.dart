import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/result.dart';
import '../../../core/platform/network_status_service.dart';
import '../../../core/supabase/retry_policy.dart';
import '../../../core/supabase/supabase_gateway.dart';
import '../../auth/data/auth_error_mapper.dart';
import '../domain/sync_models.dart';
import '../domain/sync_repository.dart';
import 'sync_table_mapper.dart';

/// Triển khai [SyncRepository] thực hiện Claim -> Pull-First LWW -> Push 11 bảng -> Server Watermark.
class SupabaseSyncRepository implements SyncRepository {
  SupabaseSyncRepository({
    required this._db,
    required this._gateway,
    required this._networkStatus,
    this._retryPolicy = const RetryPolicy(),
  });

  static const String lastSyncedAtKey = 'sync_last_synced_at';
  static const String lastSyncErrorKey = 'sync_last_error';
  static const Duration watermarkOverlap = Duration(seconds: 5);

  final AppDatabase _db;
  final SupabaseGateway _gateway;
  final NetworkStatusService _networkStatus;
  final RetryPolicy _retryPolicy;

  @override
  Stream<int> watchPendingCount(String? userId) {
    return _db.syncDao.watchPendingCount(userId: userId);
  }

  @override
  Future<int> getPendingCount(String? userId) {
    return _db.syncDao.countPendingChanges(userId: userId);
  }

  @override
  Future<int> getConflictCount(String? userId) {
    return _db.syncDao.countConflictChanges(userId: userId);
  }

  @override
  Future<DateTime?> getLastSyncedAt() async {
    final raw = await _db.appSettingsDao.getValue(lastSyncedAtKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return DateTime.parse(raw.trim()).toUtc();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getLastSyncError() {
    return _db.appSettingsDao.getValue(lastSyncErrorKey);
  }

  @override
  Future<Result<SyncBatchOutcome>> syncAll({
    required String userId,
    bool pullOnly = false,
  }) async {
    if (!_gateway.isAvailable) {
      return const Result.failure(
        AppException(
          message:
              'Dịch vụ đám mây chưa được cấu hình. Dữ liệu vẫn được lưu an toàn trên thiết bị.',
          type: AppErrorType.network,
        ),
      );
    }

    final online = await _networkStatus.isOnline();
    if (!online) {
      return const Result.failure(
        AppException(
          message: 'Đang ngoại tuyến. Thay đổi sẽ tự đồng bộ khi có mạng.',
          type: AppErrorType.network,
        ),
      );
    }

    try {
      if (!pullOnly) {
        await _db.syncDao.claimGuestData(userId);
      }

      final previousWatermark = await getLastSyncedAt();
      final pullSince = previousWatermark?.toUtc().subtract(watermarkOverlap);

      var pulledCount = 0;
      var pushedCount = 0;
      var conflictCount = 0;
      DateTime? maxServerUpdatedAt;

      DateTime? updateMaxServerTime(DateTime? candidate) {
        if (candidate == null) return maxServerUpdatedAt;
        final utc = candidate.toUtc();
        if (maxServerUpdatedAt == null || utc.isAfter(maxServerUpdatedAt!)) {
          maxServerUpdatedAt = utc;
        }
        return maxServerUpdatedAt;
      }

      // 1. Pull-First theo thứ tự cha -> con để giữ nguyên bản mới hơn trên server
      // trước khi trigger `set_updated_at()` có cơ hội kích hoạt ở bước Push.
      for (final tableName in SyncTableMapper.syncOrder) {
        final remoteRows = await _retryPolicy.execute(
          () => _gateway.pullTableUpdatedAfter(
            tableName: tableName,
            userId: userId,
            updatedAtOrAfterUtc: pullSince,
          ),
          timeout: RetryPolicy.syncTimeout,
        );

        final pullStats = await _db.syncDao.applyPulledRows(
          tableName: tableName,
          userId: userId,
          remoteRows: remoteRows,
        );
        pulledCount += pullStats.pulledCount;
        conflictCount += pullStats.conflictCount;
        updateMaxServerTime(pullStats.maxServerUpdatedAt);
      }

      // 2. Push theo thứ tự phụ thuộc cha -> con và đối soát server timestamp.
      if (!pullOnly) {
        for (final tableName in SyncTableMapper.syncOrder) {
          final pendingRows = await _db.syncDao.getPendingRowsForTable(
            tableName: tableName,
            userId: userId,
          );
          if (pendingRows.isEmpty) continue;

          try {
            final serverRows = await _retryPolicy.execute(
              () => _gateway.upsertTableRows(
                tableName: tableName,
                rows: pendingRows,
              ),
              timeout: RetryPolicy.syncTimeout,
            );

            await _db.syncDao.markRowsSynced(
              tableName: tableName,
              serverRows: serverRows,
              syncedAtUtc: DateTime.now().toUtc(),
            );
            pushedCount += serverRows.length;
            for (final row in serverRows) {
              updateMaxServerTime(
                SyncTableMapper.parseNullableUtcDateTime(row['updated_at']),
              );
            }
          } catch (batchError) {
            if (RetryPolicy.isRetryable(batchError)) {
              rethrow;
            }

            // Nếu lỗi ràng buộc dữ liệu/FK ở lô, fallback sang từng dòng để không làm hỏng các bản ghi hợp lệ.
            for (final singleRow in pendingRows) {
              final rowId = singleRow['id'] as String?;
              try {
                final serverRows = await _retryPolicy.execute(
                  () => _gateway.upsertTableRows(
                    tableName: tableName,
                    rows: [singleRow],
                  ),
                  timeout: RetryPolicy.syncTimeout,
                );
                await _db.syncDao.markRowsSynced(
                  tableName: tableName,
                  serverRows: serverRows,
                  syncedAtUtc: DateTime.now().toUtc(),
                );
                pushedCount += serverRows.length;
                for (final row in serverRows) {
                  updateMaxServerTime(
                    SyncTableMapper.parseNullableUtcDateTime(row['updated_at']),
                  );
                }
              } catch (rowError) {
                if (RetryPolicy.isRetryable(rowError)) {
                  rethrow;
                }
                if (rowId != null && rowId.isNotEmpty) {
                  await _db.syncDao.markRowConflict(
                    tableName: tableName,
                    rowId: rowId,
                  );
                }
                conflictCount++;
              }
            }
          }
        }
      }

      // 3. Cập nhật server watermark (không tiến vượt quá đồng hồ Postgres).
      var nextWatermark = previousWatermark;
      if (maxServerUpdatedAt != null) {
        if (nextWatermark == null || maxServerUpdatedAt!.isAfter(nextWatermark)) {
          nextWatermark = maxServerUpdatedAt;
        }
      } else {
        nextWatermark ??= DateTime.now().toUtc().subtract(watermarkOverlap);
      }

      await _db.appSettingsDao.setValue(
        lastSyncedAtKey,
        nextWatermark!.toUtc().toIso8601String(),
      );
      await _db.appSettingsDao.removeKey(lastSyncErrorKey);

      return Result.success(
        SyncBatchOutcome(
          pushedCount: pushedCount,
          pulledCount: pulledCount,
          conflictCount: conflictCount,
          completedAt: DateTime.now().toUtc(),
        ),
      );
    } catch (error) {
      final mapped = AuthErrorMapper.map(error);
      if (mapped.type != AppErrorType.network) {
        await _db.appSettingsDao.setValue(lastSyncErrorKey, mapped.message);
      }
      return Result.failure(mapped);
    }
  }
}

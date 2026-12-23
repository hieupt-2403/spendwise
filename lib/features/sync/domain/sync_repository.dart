import '../../../core/errors/result.dart';
import 'sync_models.dart';

/// Giao diện điều phối đồng bộ dữ liệu hai chiều giữa Drift và Supabase.
abstract interface class SyncRepository {
  Stream<int> watchPendingCount(String? userId);
  Future<int> getPendingCount(String? userId);
  Future<int> getConflictCount(String? userId);
  Future<DateTime?> getLastSyncedAt();
  Future<String?> getLastSyncError();
  Future<Result<SyncBatchOutcome>> syncAll({
    required String userId,
    bool pullOnly = false,
  });
}

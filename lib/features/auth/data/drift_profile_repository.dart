import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../domain/auth_models.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_validators.dart';

/// Triển khai [ProfileRepository] dựa trên Drift (`ProfilesDao`).
class DriftProfileRepository implements ProfileRepository {
  DriftProfileRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<UserProfileModel?> watchProfile(String userId) {
    return _db.profilesDao.watchById(userId).map(
          (row) => row == null ? null : _toModel(row),
        );
  }

  @override
  Future<Result<UserProfileModel>> ensureProfile({
    required String userId,
    String? displayName,
    bool isExplicitUserInput = false,
  }) async {
    try {
      final existing = await _db.profilesDao.getById(userId);
      if (existing != null) {
        return Result.success(_toModel(existing));
      }

      final resolvedName = AuthValidators.resolveFallbackDisplayName(
        providedName: displayName,
      );
      // Nếu chỉ là fallback khởi tạo (chưa có hồ sơ local và không phải người dùng tự nhập),
      // seed `epoch(0)` UTC để hồ sơ đã có trên cloud luôn thắng trong chu trình Pull-First LWW.
      final updatedAtUtc = isExplicitUserInput
          ? DateTime.now().toUtc()
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

      await _db.profilesDao.upsertLocalProfile(
        id: userId,
        displayName: resolvedName,
        currency: 'VND',
        locale: 'vi_VN',
        syncStatus: SyncStatus.pending,
        updatedAtUtc: updatedAtUtc,
      );

      final created = await _db.profilesDao.getById(userId);
      if (created == null) {
        return const Result.failure(
          AppException(
            message: 'Không thể khởi tạo hồ sơ người dùng cục bộ.',
            type: AppErrorType.database,
          ),
        );
      }
      return Result.success(_toModel(created));
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<UserProfileModel>> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    try {
      final validationError = AuthValidators.validateDisplayName(
        displayName,
        required: true,
      );
      if (validationError != null) {
        return Result.failure(
          AppException(
            message: validationError,
            type: AppErrorType.validation,
          ),
        );
      }

      final trimmed = displayName.trim();
      await _db.profilesDao.updateDisplayName(
        id: userId,
        displayName: trimmed,
      );

      final updated = await _db.profilesDao.getById(userId);
      if (updated == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy hồ sơ sau khi cập nhật.',
            type: AppErrorType.database,
          ),
        );
      }
      return Result.success(_toModel(updated));
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  UserProfileModel _toModel(Profile row) {
    return UserProfileModel(
      id: row.id,
      displayName: row.displayName,
      currency: row.currency,
      locale: row.locale,
      createdAt: row.createdAt.toUtc(),
      updatedAt: row.updatedAt.toUtc(),
      deletedAt: row.deletedAt?.toUtc(),
    );
  }
}

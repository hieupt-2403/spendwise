import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/uuid_generator.dart';
import '../domain/category_model.dart';
import '../domain/category_repository.dart';
import 'category_mapper.dart';

/// Triển khai [CategoryRepository] dựa trên Drift (`CategoriesDao`).
class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(
    this._db, {
    this._currentUserIdGetter,
  });

  final AppDatabase _db;
  final String? Function()? _currentUserIdGetter;

  @override
  Stream<List<CategoryModel>> watchActiveCategories({CategoryType? type}) {
    return _db.categoriesDao
        .watchAll(type: type?.dbValue, includeArchived: false)
        .map((rows) => rows.map(CategoryMapper.toDomain).toList());
  }

  @override
  Stream<List<CategoryModel>> watchArchivedCategories({CategoryType? type}) {
    return _db.categoriesDao
        .watchAll(type: type?.dbValue, includeArchived: true)
        .map(
          (rows) => rows
              .where((r) => r.isArchived)
              .map(CategoryMapper.toDomain)
              .toList(),
        );
  }

  @override
  Stream<List<CategoryModel>> watchAllCategories({bool includeArchived = true}) {
    return _db.categoriesDao
        .watchAll(includeArchived: includeArchived)
        .map((rows) => rows.map(CategoryMapper.toDomain).toList());
  }

  @override
  Stream<CategoryModel?> watchCategoryById(String categoryId) {
    return watchAllCategories(includeArchived: true).map((items) {
      for (final item in items) {
        if (item.id == categoryId) return item;
      }
      return null;
    });
  }

  @override
  Future<bool> hasTransactions(String categoryId) {
    return _db.categoriesDao.hasTransactions(categoryId);
  }

  @override
  Future<Result<CategoryModel>> createCategory({
    required String name,
    required CategoryType type,
    required String colorHex,
    required String iconKey,
  }) async {
    try {
      final trimmedName = name.trim();
      final validationError = _validateName(trimmedName);
      if (validationError != null) {
        return Result.failure(validationError);
      }

      final activeSameType = await _db.categoriesDao
          .watchAll(type: type.dbValue, includeArchived: false)
          .first;
      final normalized = normalizeCategoryName(trimmedName);
      final duplicated = activeSameType.any(
        (c) => normalizeCategoryName(c.name) == normalized,
      );
      if (duplicated) {
        return const Result.failure(
          AppException(
            message: 'Tên danh mục đã tồn tại trong cùng loại.',
            type: AppErrorType.validation,
          ),
        );
      }

      final all = await _db.categoriesDao.getAll();
      final nextSortOrder = all.isEmpty
          ? 0
          : all.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) + 1;

      final now = DateTime.now();
      final model = CategoryModel(
        id: UuidGenerator.v4(),
        userId: _currentUserIdGetter?.call(),
        name: trimmedName,
        type: type,
        iconKey: iconKey.trim(),
        colorHex: colorHex.trim().toUpperCase(),
        isDefault: false,
        isArchived: false,
        sortOrder: nextSortOrder,
        createdAt: now,
        updatedAt: now,
      );

      await _db.categoriesDao.insertCategory(
        CategoryMapper.toCompanion(model, syncStatus: SyncStatus.pending),
      );
      return Result.success(model);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<CategoryModel>> updateCategory({
    required String id,
    required String name,
    required String colorHex,
    required String iconKey,
    CategoryType? type,
  }) async {
    try {
      final existingRow = await _db.categoriesDao.getById(id);
      if (existingRow == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy danh mục cần chỉnh sửa.',
            type: AppErrorType.validation,
          ),
        );
      }

      final existing = CategoryMapper.toDomain(existingRow);
      final trimmedName = name.trim();
      final validationError = _validateName(trimmedName);
      if (validationError != null) {
        return Result.failure(validationError);
      }

      final targetType = type ?? existing.type;
      if (targetType != existing.type) {
        if (existing.isDefault) {
          return const Result.failure(
            AppException(
              message: 'Không thể đổi loại thu/chi của danh mục mặc định.',
              type: AppErrorType.validation,
            ),
          );
        }
        final hasTx = await _db.categoriesDao.hasTransactions(id);
        if (hasTx) {
          return const Result.failure(
            AppException(
              message:
                  'Không thể đổi loại thu/chi vì danh mục đã có giao dịch liên kết.',
              type: AppErrorType.validation,
            ),
          );
        }
      }

      if (!existing.isArchived) {
        final activeSameType = await _db.categoriesDao
            .watchAll(type: targetType.dbValue, includeArchived: false)
            .first;
        final normalized = normalizeCategoryName(trimmedName);
        final duplicated = activeSameType.any(
          (c) => c.id != id && normalizeCategoryName(c.name) == normalized,
        );
        if (duplicated) {
          return const Result.failure(
            AppException(
              message: 'Tên danh mục đã tồn tại trong cùng loại.',
              type: AppErrorType.validation,
            ),
          );
        }
      }

      final updated = CategoryModel(
        id: existing.id,
        userId: existing.isDefault
            ? null
            : (existing.userId ?? _currentUserIdGetter?.call()),
        name: trimmedName,
        type: targetType,
        iconKey: iconKey.trim(),
        colorHex: colorHex.trim().toUpperCase(),
        isDefault: existing.isDefault,
        isArchived: existing.isArchived,
        sortOrder: existing.sortOrder,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
        deletedAt: existing.deletedAt,
      );

      await _db.categoriesDao.updateCategory(
        CategoryMapper.toCompanion(updated, syncStatus: SyncStatus.pending),
      );
      return Result.success(updated);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> archiveCategory(String id) async {
    try {
      final existingRow = await _db.categoriesDao.getById(id);
      if (existingRow == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy danh mục cần ẩn.',
            type: AppErrorType.validation,
          ),
        );
      }

      final existing = CategoryMapper.toDomain(existingRow);
      if (existing.isProtectedOther) {
        return const Result.failure(
          AppException(
            message:
                'Không thể ẩn danh mục "Khác" mặc định vì mỗi loại thu/chi luôn cần danh mục này.',
            type: AppErrorType.validation,
          ),
        );
      }

      await _db.categoriesDao.archiveCategory(id);
      return const Result.success(null);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> restoreCategory(String id) async {
    try {
      final existingRow = await _db.categoriesDao.getById(id);
      if (existingRow == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy danh mục cần khôi phục.',
            type: AppErrorType.validation,
          ),
        );
      }
      if (!existingRow.isArchived) {
        return const Result.success(null);
      }

      final activeSameType = await _db.categoriesDao
          .watchAll(type: existingRow.type, includeArchived: false)
          .first;
      final normalized = normalizeCategoryName(existingRow.name);
      final duplicated = activeSameType.any(
        (c) => normalizeCategoryName(c.name) == normalized,
      );
      if (duplicated) {
        return const Result.failure(
          AppException(
            message:
                'Tên danh mục này đang trùng với một danh mục đang hoạt động. Vui lòng đổi tên trước khi khôi phục.',
            type: AppErrorType.validation,
          ),
        );
      }

      await _db.categoriesDao.restoreCategory(id);
      return const Result.success(null);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> deleteCategory(String id) async {
    try {
      final existingRow = await _db.categoriesDao.getById(id);
      if (existingRow == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy danh mục cần xóa.',
            type: AppErrorType.validation,
          ),
        );
      }

      final existing = CategoryMapper.toDomain(existingRow);
      if (existing.isDefault) {
        return const Result.failure(
          AppException(
            message:
                'Không thể xóa danh mục mặc định. Bạn có thể ẩn danh mục này nếu không phải "Khác".',
            type: AppErrorType.validation,
          ),
        );
      }

      final hasTx = await _db.categoriesDao.hasTransactions(id);
      if (hasTx) {
        return const Result.failure(
          AppException(
            message:
                'Không thể xóa danh mục vì đã có giao dịch liên kết. Vui lòng chọn Ẩn (lưu trữ) để giữ nguyên lịch sử.',
            type: AppErrorType.validation,
          ),
        );
      }

      await _db.categoriesDao.softDelete(id);
      return const Result.success(null);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  AppException? _validateName(String trimmedName) {
    if (trimmedName.length < CategoryConstraints.minNameLength) {
      return const AppException(
        message: 'Vui lòng nhập tên danh mục.',
        type: AppErrorType.validation,
      );
    }
    if (trimmedName.length > CategoryConstraints.maxNameLength) {
      return const AppException(
        message:
            'Tên danh mục không được vượt quá ${CategoryConstraints.maxNameLength} ký tự.',
        type: AppErrorType.validation,
      );
    }
    return null;
  }
}

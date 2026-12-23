import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/uuid_generator.dart';
import '../domain/budget_model.dart';
import '../domain/budget_repository.dart';
import 'budget_mapper.dart';

/// Triển khai [BudgetRepository] bằng Drift (offline-first).
class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<BudgetModel>> watchBudgetsForMonth(DateTime monthStart) {
    return _db.budgetsDao
        .watchByMonth(monthStart)
        .map((rows) => rows.map(BudgetMapper.fromRow).toList());
  }

  @override
  Stream<BudgetModel?> watchBudgetById(String id) {
    return _db.budgetsDao
        .watchById(id)
        .map((row) => row == null ? null : BudgetMapper.fromRow(row));
  }

  @override
  Future<Result<BudgetModel>> createBudget({
    required String categoryId,
    required int amountLimit,
    required DateTime month,
  }) async {
    try {
      final limitError = _validateLimit(amountLimit);
      if (limitError != null) return Result.failure(limitError);

      final normalizedMonth = DateTime(month.year, month.month, 1);

      final created = await _db.transaction(() async {
        final category = await _db.categoriesDao.getById(categoryId);
        if (category == null || category.deletedAt != null) {
          throw const AppException(
            message: 'Danh mục đã chọn không tồn tại.',
            type: AppErrorType.validation,
          );
        }
        if (category.type != 'expense') {
          throw const AppException(
            message: 'Ngân sách chỉ áp dụng cho danh mục Chi.',
            type: AppErrorType.validation,
          );
        }

        final existing = await _db.budgetsDao.findActiveByCategoryAndMonth(
          categoryId: categoryId,
          startMonth: normalizedMonth,
        );
        if (existing != null) {
          throw AppException(
            message:
                'Danh mục "${category.name}" đã có ngân sách trong tháng này. Hãy chỉnh sửa hạn mức hiện có.',
            type: AppErrorType.validation,
          );
        }

        final id = UuidGenerator.v4();
        final nowUtc = DateTime.now().toUtc();
        await _db.budgetsDao.insertBudget(
          BudgetMapper.toInsertCompanion(
            id: id,
            categoryId: categoryId,
            amountLimit: amountLimit,
            month: normalizedMonth,
            nowUtc: nowUtc,
          ),
        );
        final saved = await _db.budgetsDao.getById(id);
        return BudgetMapper.fromRow(saved!);
      });

      return Result.success(created);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<BudgetModel>> updateBudget({
    required String id,
    required int amountLimit,
  }) async {
    try {
      final limitError = _validateLimit(amountLimit);
      if (limitError != null) return Result.failure(limitError);

      final updated = await _db.transaction(() async {
        final existing = await _db.budgetsDao.getById(id);
        if (existing == null || existing.deletedAt != null) {
          throw const AppException(
            message: 'Ngân sách không tồn tại hoặc đã bị xóa.',
            type: AppErrorType.validation,
          );
        }

        await _db.budgetsDao.updateBudget(
          BudgetMapper.toUpdateCompanion(
            existing: existing,
            amountLimit: amountLimit,
            nowUtc: DateTime.now().toUtc(),
          ),
        );
        final saved = await _db.budgetsDao.getById(id);
        return BudgetMapper.fromRow(saved!);
      });

      return Result.success(updated);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<void>> deleteBudget(String id) async {
    try {
      await _db.budgetsDao.softDelete(id);
      return const Result.success(null);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  AppException? _validateLimit(int amountLimit) {
    if (amountLimit < BudgetConstraints.minAmountLimit) {
      return const AppException(
        message: 'Hạn mức ngân sách phải lớn hơn 0.',
        type: AppErrorType.validation,
      );
    }
    if (amountLimit > BudgetConstraints.maxAmountLimit) {
      return const AppException(
        message: 'Hạn mức vượt quá giới hạn 999.999.999.999 ₫.',
        type: AppErrorType.validation,
      );
    }
    return null;
  }
}

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/uuid_generator.dart';
import '../domain/goal_model.dart';
import '../domain/goal_repository.dart';
import 'goal_mapper.dart';

/// Triển khai [GoalRepository] bằng Drift (mọi thao tác đóng góp chạy trong transaction ACID).
class DriftGoalRepository implements GoalRepository {
  DriftGoalRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<SavingGoalModel>> watchGoals() {
    return _db.goalsDao
        .watchAll()
        .map((rows) => rows.map(GoalMapper.fromGoalRow).toList());
  }

  @override
  Stream<SavingGoalModel?> watchGoalById(String id) {
    return _db.goalsDao
        .watchById(id)
        .map((row) => row == null ? null : GoalMapper.fromGoalRow(row));
  }

  @override
  Stream<List<SavingGoalContributionModel>> watchContributions(String goalId) {
    return _db.goalsDao
        .watchContributions(goalId)
        .map((rows) => rows.map(GoalMapper.fromContributionRow).toList());
  }

  @override
  Future<Result<SavingGoalModel>> createGoal({
    required String name,
    required int targetAmount,
    DateTime? targetDate,
    required String iconKey,
    required String colorHex,
  }) async {
    try {
      final trimmedName = name.trim();
      final error = _validateGoalInput(
        name: trimmedName,
        targetAmount: targetAmount,
      );
      if (error != null) return Result.failure(error);

      final created = await _db.transaction(() async {
        final id = UuidGenerator.v4();
        final nowUtc = DateTime.now().toUtc();
        await _db.goalsDao.insertGoal(
          GoalMapper.toGoalInsertCompanion(
            id: id,
            name: trimmedName,
            targetAmount: targetAmount,
            targetDate: targetDate,
            iconKey: iconKey,
            colorHex: colorHex,
            nowUtc: nowUtc,
          ),
        );
        final saved = await _db.goalsDao.getById(id);
        return GoalMapper.fromGoalRow(saved!);
      });

      return Result.success(created);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<SavingGoalModel>> updateGoal({
    required String id,
    required String name,
    required int targetAmount,
    DateTime? targetDate,
    required String iconKey,
    required String colorHex,
  }) async {
    try {
      final trimmedName = name.trim();
      final error = _validateGoalInput(
        name: trimmedName,
        targetAmount: targetAmount,
      );
      if (error != null) return Result.failure(error);

      final updated = await _db.transaction(() async {
        final existing = await _db.goalsDao.getById(id);
        if (existing == null || existing.deletedAt != null) {
          throw const AppException(
            message: 'Mục tiêu không tồn tại hoặc đã bị xóa.',
            type: AppErrorType.validation,
          );
        }

        final isCompleted = existing.currentAmount >= targetAmount;
        await _db.goalsDao.updateGoal(
          existing.toCompanion(false).copyWith(
                name: Value(trimmedName),
                targetAmount: Value(targetAmount),
                targetDate: Value(targetDate?.toUtc()),
                icon: Value(iconKey),
                color: Value(colorHex),
                isCompleted: Value(isCompleted),
                updatedAt: Value(DateTime.now().toUtc()),
                syncStatus: const Value(SyncStatus.pending),
              ),
        );
        final saved = await _db.goalsDao.getById(id);
        return GoalMapper.fromGoalRow(saved!);
      });

      return Result.success(updated);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<void>> deleteGoal(String id) async {
    try {
      await _db.goalsDao.softDelete(id);
      return const Result.success(null);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<SavingGoalContributionModel>> addContribution({
    required String goalId,
    String? walletId,
    required int amount,
    required DateTime contributedAt,
    String? note,
  }) async {
    try {
      if (amount < GoalConstraints.minAmount) {
        return const Result.failure(
          AppException(
            message: 'Số tiền nạp phải lớn hơn 0.',
            type: AppErrorType.validation,
          ),
        );
      }
      if (amount > GoalConstraints.maxAmount) {
        return const Result.failure(
          AppException(
            message: 'Số tiền nạp vượt quá giới hạn 999.999.999.999 ₫.',
            type: AppErrorType.validation,
          ),
        );
      }
      final trimmedNote = note?.trim();
      if (trimmedNote != null &&
          trimmedNote.length > GoalConstraints.maxNoteLength) {
        return const Result.failure(
          AppException(
            message: 'Ghi chú không được vượt quá 200 ký tự.',
            type: AppErrorType.validation,
          ),
        );
      }

      final created = await _db.transaction(() async {
        final goal = await _db.goalsDao.getById(goalId);
        if (goal == null || goal.deletedAt != null) {
          throw const AppException(
            message: 'Mục tiêu không tồn tại hoặc đã bị xóa.',
            type: AppErrorType.validation,
          );
        }

        // Nếu có chọn ví nguồn: kiểm tra ví tồn tại, đang hoạt động và đủ số dư.
        final normalizedWalletId =
            (walletId == null || walletId.trim().isEmpty) ? null : walletId;
        if (normalizedWalletId != null) {
          final wallet = await _db.walletsDao.getById(normalizedWalletId);
          if (wallet == null || wallet.deletedAt != null) {
            throw const AppException(
              message: 'Ví nguồn không tồn tại.',
              type: AppErrorType.validation,
            );
          }
          if (wallet.isArchived) {
            throw const AppException(
              message: 'Không thể nạp tiền từ ví đã lưu trữ.',
              type: AppErrorType.validation,
            );
          }
          final availableBalance =
              await _db.walletsDao.computeBalance(normalizedWalletId);
          if (amount > availableBalance) {
            throw AppException(
              message:
                  'Số dư ví "${wallet.name}" không đủ (hiện có ${CurrencyFormatter.formatVnd(availableBalance)}).',
              type: AppErrorType.validation,
            );
          }
        }

        final id = UuidGenerator.v4();
        final nowUtc = DateTime.now().toUtc();
        await _db.goalsDao.insertContribution(
          GoalMapper.toContributionInsertCompanion(
            id: id,
            goalId: goalId,
            walletId: normalizedWalletId,
            amount: amount,
            contributedAt: contributedAt,
            note: (trimmedNote == null || trimmedNote.isEmpty)
                ? null
                : trimmedNote,
            nowUtc: nowUtc,
          ),
        );

        await _recomputeGoalProgress(goal);
        final saved = await _db.goalsDao.getContributionById(id);
        return GoalMapper.fromContributionRow(saved!);
      });

      return Result.success(created);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<void>> deleteContribution(String contributionId) async {
    try {
      await _db.transaction(() async {
        final existing = await _db.goalsDao.getContributionById(contributionId);
        if (existing == null || existing.deletedAt != null) {
          throw const AppException(
            message: 'Khoản đóng góp không tồn tại hoặc đã bị xóa.',
            type: AppErrorType.validation,
          );
        }
        await _db.goalsDao.softDeleteContribution(contributionId);
        final goal = await _db.goalsDao.getById(existing.goalId);
        if (goal != null && goal.deletedAt == null) {
          await _recomputeGoalProgress(goal);
        }
      });
      return const Result.success(null);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  Future<void> _recomputeGoalProgress(SavingGoal goal) async {
    final total = await _db.goalsDao.sumActiveContributions(goal.id);
    final isCompleted = total >= goal.targetAmount;
    await _db.goalsDao.updateGoal(
      goal.toCompanion(false).copyWith(
            currentAmount: Value(total),
            isCompleted: Value(isCompleted),
            updatedAt: Value(DateTime.now().toUtc()),
            syncStatus: const Value(SyncStatus.pending),
          ),
    );
  }

  AppException? _validateGoalInput({
    required String name,
    required int targetAmount,
  }) {
    if (name.length < GoalConstraints.minNameLength ||
        name.length > GoalConstraints.maxNameLength) {
      return const AppException(
        message: 'Tên mục tiêu phải từ 1 đến 40 ký tự.',
        type: AppErrorType.validation,
      );
    }
    if (targetAmount < GoalConstraints.minAmount) {
      return const AppException(
        message: 'Số tiền mục tiêu phải lớn hơn 0.',
        type: AppErrorType.validation,
      );
    }
    if (targetAmount > GoalConstraints.maxAmount) {
      return const AppException(
        message: 'Số tiền mục tiêu vượt quá giới hạn 999.999.999.999 ₫.',
        type: AppErrorType.validation,
      );
    }
    return null;
  }
}

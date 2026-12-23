import 'dart:async';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/uuid_generator.dart';
import '../domain/wallet_balance_calculator.dart';
import '../domain/wallet_model.dart';
import '../domain/wallet_repository.dart';
import 'wallet_mapper.dart';

/// Triển khai [WalletRepository] dựa trên Drift (`WalletsDao`).
class DriftWalletRepository implements WalletRepository {
  DriftWalletRepository(
    this._db, {
    this._currentUserIdGetter,
  });

  final AppDatabase _db;
  final String? Function()? _currentUserIdGetter;

  @override
  Stream<List<WalletWithBalance>> watchActiveWallets() {
    return watchAllWallets(includeArchived: false);
  }

  @override
  Stream<List<WalletWithBalance>> watchArchivedWallets() {
    return watchAllWallets(includeArchived: true).map(
      (items) => items.where((item) => item.wallet.isArchived).toList(),
    );
  }

  @override
  Stream<List<WalletWithBalance>> watchAllWallets({
    bool includeArchived = true,
  }) {
    final walletsStream =
        _db.walletsDao.watchAll(includeArchived: includeArchived);
    final txsStream = _db.walletsDao.watchAllTransactionsForBalance();
    final contributionsStream = _db.goalsDao.watchAllActiveContributions();

    return _combineLatest3(
      walletsStream,
      txsStream,
      contributionsStream,
      (wallets, transactions, contributions) {
        final entries =
            transactions.map(WalletMapper.toTransactionEntry).toList();
        final contributedByWallet = <String, int>{};
        for (final c in contributions) {
          final wId = c.walletId;
          if (wId == null || wId.isEmpty) continue;
          contributedByWallet[wId] = (contributedByWallet[wId] ?? 0) + c.amount;
        }
        return wallets.map((row) {
          final model = WalletMapper.toDomain(row);
          final txBalance = calculateWalletBalance(
            initialBalance: model.initialBalance,
            walletId: model.id,
            transactions: entries,
          );
          final balance = txBalance - (contributedByWallet[model.id] ?? 0);
          final hasTx = walletHasAnyTransaction(
            walletId: model.id,
            transactions: entries,
          );
          return WalletWithBalance(
            wallet: model,
            currentBalance: balance,
            hasTransactions: hasTx,
          );
        }).toList();
      },
    );
  }

  @override
  Stream<WalletWithBalance?> watchWalletById(String walletId) {
    return watchAllWallets(includeArchived: true).map((items) {
      for (final item in items) {
        if (item.wallet.id == walletId) return item;
      }
      return null;
    });
  }

  @override
  Future<Result<WalletModel>> createWallet({
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  }) async {
    try {
      final trimmedName = name.trim();
      final validationError = _validateFields(
        trimmedName: trimmedName,
        initialBalance: initialBalance,
      );
      if (validationError != null) {
        return Result.failure(validationError);
      }

      final activeWallets = await _db.walletsDao.watchAll().first;
      if (activeWallets.length >= WalletConstraints.maxActiveWallets) {
        return const Result.failure(
          AppException(
            message:
                'Bạn đã đạt giới hạn tối đa ${WalletConstraints.maxActiveWallets} ví đang hoạt động. Vui lòng lưu trữ hoặc xóa ví không dùng trước khi thêm mới.',
            type: AppErrorType.validation,
          ),
        );
      }

      final normalized = normalizeEntityName(trimmedName);
      final duplicated = activeWallets.any(
        (w) => normalizeEntityName(w.name) == normalized,
      );
      if (duplicated) {
        return const Result.failure(
          AppException(
            message: 'Tên ví đã tồn tại trong danh sách đang hoạt động.',
            type: AppErrorType.validation,
          ),
        );
      }

      final now = DateTime.now();
      final nextSortOrder = activeWallets.isEmpty
          ? 0
          : activeWallets
                  .map((w) => w.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;

      final model = WalletModel(
        id: UuidGenerator.v4(),
        userId: _currentUserIdGetter?.call(),
        name: trimmedName,
        type: type,
        initialBalance: initialBalance,
        colorHex: colorHex.trim().toUpperCase(),
        iconKey: iconKey.trim(),
        isArchived: false,
        sortOrder: nextSortOrder,
        createdAt: now,
        updatedAt: now,
      );

      await _db.walletsDao.insertWallet(
        WalletMapper.toCompanion(model, syncStatus: SyncStatus.pending),
      );
      return Result.success(model);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<WalletModel>> updateWallet({
    required String id,
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  }) async {
    try {
      final existing = await _db.walletsDao.getById(id);
      if (existing == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy ví cần chỉnh sửa.',
            type: AppErrorType.validation,
          ),
        );
      }

      final trimmedName = name.trim();
      final validationError = _validateFields(
        trimmedName: trimmedName,
        initialBalance: initialBalance,
      );
      if (validationError != null) {
        return Result.failure(validationError);
      }

      final existingType = WalletType.fromDb(existing.type);
      if (existingType != type) {
        final hasTx = await _db.walletsDao.hasTransactions(id);
        if (hasTx) {
          return const Result.failure(
            AppException(
              message:
                  'Không thể đổi loại ví vì ví đã có giao dịch liên kết.',
              type: AppErrorType.validation,
            ),
          );
        }
      }

      if (!existing.isArchived) {
        final activeWallets = await _db.walletsDao.watchAll().first;
        final normalized = normalizeEntityName(trimmedName);
        final duplicated = activeWallets.any(
          (w) => w.id != id && normalizeEntityName(w.name) == normalized,
        );
        if (duplicated) {
          return const Result.failure(
            AppException(
              message: 'Tên ví đã tồn tại trong danh sách đang hoạt động.',
              type: AppErrorType.validation,
            ),
          );
        }
      }

      final updated = WalletModel(
        id: existing.id,
        userId: existing.userId ?? _currentUserIdGetter?.call(),
        name: trimmedName,
        type: type,
        initialBalance: initialBalance,
        colorHex: colorHex.trim().toUpperCase(),
        iconKey: iconKey.trim(),
        isArchived: existing.isArchived,
        sortOrder: existing.sortOrder,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
        deletedAt: existing.deletedAt,
      );

      await _db.walletsDao.updateWallet(
        WalletMapper.toCompanion(updated, syncStatus: SyncStatus.pending),
      );
      return Result.success(updated);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> archiveWallet(String id) async {
    try {
      final existing = await _db.walletsDao.getById(id);
      if (existing == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy ví cần lưu trữ.',
            type: AppErrorType.validation,
          ),
        );
      }
      await _db.walletsDao.archiveWallet(id);
      return const Result.success(null);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> restoreWallet(String id) async {
    try {
      final existing = await _db.walletsDao.getById(id);
      if (existing == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy ví cần khôi phục.',
            type: AppErrorType.validation,
          ),
        );
      }
      if (!existing.isArchived) {
        return const Result.success(null);
      }

      final activeWallets = await _db.walletsDao.watchAll().first;
      if (activeWallets.length >= WalletConstraints.maxActiveWallets) {
        return const Result.failure(
          AppException(
            message:
                'Đã đạt giới hạn tối đa ${WalletConstraints.maxActiveWallets} ví đang hoạt động. Vui lòng lưu trữ hoặc xóa bớt ví trước khi khôi phục.',
            type: AppErrorType.validation,
          ),
        );
      }

      final normalized = normalizeEntityName(existing.name);
      final duplicated = activeWallets.any(
        (w) => normalizeEntityName(w.name) == normalized,
      );
      if (duplicated) {
        return const Result.failure(
          AppException(
            message:
                'Tên ví này đang trùng với một ví đang hoạt động. Vui lòng đổi tên ví trước khi khôi phục.',
            type: AppErrorType.validation,
          ),
        );
      }

      await _db.walletsDao.restoreWallet(id);
      return const Result.success(null);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> deleteWallet(String id) async {
    try {
      final existing = await _db.walletsDao.getById(id);
      if (existing == null) {
        return const Result.failure(
          AppException(
            message: 'Không tìm thấy ví cần xóa.',
            type: AppErrorType.validation,
          ),
        );
      }

      final hasTx = await _db.walletsDao.hasTransactions(id);
      if (hasTx) {
        return const Result.failure(
          AppException(
            message:
                'Không thể xóa ví vì đã có giao dịch liên kết. Vui lòng chọn Lưu trữ để giữ nguyên lịch sử.',
            type: AppErrorType.validation,
          ),
        );
      }

      await _db.walletsDao.softDelete(id);
      return const Result.success(null);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  @override
  Future<Result<void>> reorderWallets(List<String> orderedWalletIds) async {
    try {
      await _db.walletsDao.reorderWallets(orderedWalletIds);
      return const Result.success(null);
    } catch (error) {
      return Result.failure(ErrorMapper.map(error));
    }
  }

  AppException? _validateFields({
    required String trimmedName,
    required int initialBalance,
  }) {
    if (trimmedName.length < WalletConstraints.minNameLength) {
      return const AppException(
        message: 'Vui lòng nhập tên ví.',
        type: AppErrorType.validation,
      );
    }
    if (trimmedName.length > WalletConstraints.maxNameLength) {
      return const AppException(
        message:
            'Tên ví không được vượt quá ${WalletConstraints.maxNameLength} ký tự.',
        type: AppErrorType.validation,
      );
    }
    if (initialBalance < WalletConstraints.minInitialBalance) {
      return const AppException(
        message: 'Số dư ban đầu không được là số âm.',
        type: AppErrorType.validation,
      );
    }
    if (initialBalance > WalletConstraints.maxInitialBalance) {
      return const AppException(
        message: 'Số dư ban đầu vượt quá giới hạn cho phép.',
        type: AppErrorType.validation,
      );
    }
    return null;
  }
}

/// Kết hợp ba stream mà không cần thêm package `rxdart`.
Stream<R> _combineLatest3<A, B, C, R>(
  Stream<A> streamA,
  Stream<B> streamB,
  Stream<C> streamC,
  R Function(A a, B b, C c) combiner,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  StreamSubscription<C>? subC;
  A? latestA;
  B? latestB;
  C? latestC;
  var hasA = false;
  var hasB = false;
  var hasC = false;

  void emit() {
    if (hasA && hasB && hasC && !controller.isClosed) {
      controller.add(combiner(latestA as A, latestB as B, latestC as C));
    }
  }

  controller = StreamController<R>(
    onListen: () {
      subA = streamA.listen(
        (value) {
          latestA = value;
          hasA = true;
          emit();
        },
        onError: controller.addError,
      );
      subB = streamB.listen(
        (value) {
          latestB = value;
          hasB = true;
          emit();
        },
        onError: controller.addError,
      );
      subC = streamC.listen(
        (value) {
          latestC = value;
          hasC = true;
          emit();
        },
        onError: controller.addError,
      );
    },
    onCancel: () async {
      await subA?.cancel();
      await subB?.cancel();
      await subC?.cancel();
    },
  );

  return controller.stream;
}

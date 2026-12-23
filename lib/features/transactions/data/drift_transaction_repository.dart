import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../../core/utils/vietnamese_text_normalizer.dart';
import '../domain/transaction_aggregator.dart';
import '../domain/transaction_filter.dart';
import '../domain/transaction_model.dart';
import '../domain/transaction_repository.dart';
import 'transaction_mapper.dart';

/// Triển khai [TransactionRepository] sử dụng Drift (offline-first).
class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(
    this._db, {
    this._currentUserIdGetter,
  });

  final AppDatabase _db;
  final String? Function()? _currentUserIdGetter;

  static String _lastWalletKey(TransactionType type) =>
      'last_${type.dbValue}_wallet_id';

  static String _lastSecondaryKey(TransactionType type) =>
      type == TransactionType.transfer
          ? 'last_transfer_to_wallet_id'
          : 'last_${type.dbValue}_category_id';

  ({DateTime? startUtc, DateTime? endUtc}) _resolveBoundsUtc(
    TransactionFilter filter,
  ) {
    final bounds = resolveDatePresetBounds(
      filter.datePreset,
      customStart: filter.startDate,
      customEnd: filter.endDate,
    );
    return (
      startUtc: bounds.start?.toUtc(),
      endUtc: bounds.end?.toUtc(),
    );
  }

  @override
  Future<Result<TransactionPageResult>> getTransactionsPage({
    required TransactionFilter filter,
    int page = 0,
    int pageSize = TransactionConstraints.defaultPageSize,
    Map<String, String> categoryNamesById = const {},
  }) async {
    try {
      final safePage = page < 0 ? 0 : page;
      final safePageSize = pageSize <= 0
          ? TransactionConstraints.defaultPageSize
          : pageSize;
      final bounds = _resolveBoundsUtc(filter);
      final typeStrings = filter.types.map((e) => e.dbValue).toSet();
      final normalizedKeyword = normalizeVietnamese(filter.keyword);

      if (normalizedKeyword.isNotEmpty) {
        // Khi có từ khóa tiếng Việt không dấu: pre-filter SQL rồi lọc chuẩn hóa ở Dart.
        final allRows = await _db.transactionsDao.getFilteredAll(
          startUtc: bounds.startUtc,
          endUtc: bounds.endUtc,
          types: typeStrings,
          walletIds: filter.walletIds,
          categoryIds: filter.categoryIds,
          minAmount: filter.minAmount,
          maxAmount: filter.maxAmount,
        );

        final matched = allRows
            .map(TransactionMapper.fromRow)
            .where((tx) => _matchesKeyword(tx, normalizedKeyword, categoryNamesById))
            .toList();

        final summary = computeTransactionSummary(matched);
        final startIdx = safePage * safePageSize;
        final pageItems = startIdx >= matched.length
            ? <TransactionModel>[]
            : matched.skip(startIdx).take(safePageSize).toList();
        final hasMore = startIdx + pageItems.length < matched.length;

        return Result.success(
          TransactionPageResult(
            items: pageItems,
            summary: summary,
            totalCount: matched.length,
            hasMore: hasMore,
          ),
        );
      }

      final rows = await _db.transactionsDao.getFilteredPage(
        startUtc: bounds.startUtc,
        endUtc: bounds.endUtc,
        types: typeStrings,
        walletIds: filter.walletIds,
        categoryIds: filter.categoryIds,
        minAmount: filter.minAmount,
        maxAmount: filter.maxAmount,
        limit: safePageSize,
        offset: safePage * safePageSize,
      );

      final rawSummary = await _db.transactionsDao.computeSummaryFiltered(
        startUtc: bounds.startUtc,
        endUtc: bounds.endUtc,
        types: typeStrings,
        walletIds: filter.walletIds,
        categoryIds: filter.categoryIds,
        minAmount: filter.minAmount,
        maxAmount: filter.maxAmount,
      );

      final items = rows.map(TransactionMapper.fromRow).toList();
      final totalCount = rawSummary.count;
      final hasMore = (safePage + 1) * safePageSize < totalCount;

      return Result.success(
        TransactionPageResult(
          items: items,
          summary: TransactionSummary(
            totalIncome: rawSummary.totalIncome,
            totalExpense: rawSummary.totalExpense,
            count: totalCount,
          ),
          totalCount: totalCount,
          hasMore: hasMore,
        ),
      );
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Stream<List<TransactionModel>> watchTransactions(
    TransactionFilter filter, {
    int? limit,
    Map<String, String> categoryNamesById = const {},
  }) {
    final bounds = _resolveBoundsUtc(filter);
    final typeStrings = filter.types.map((e) => e.dbValue).toSet();
    final normalizedKeyword = normalizeVietnamese(filter.keyword);

    return _db.transactionsDao
        .watchFiltered(
          startUtc: bounds.startUtc,
          endUtc: bounds.endUtc,
          types: typeStrings,
          walletIds: filter.walletIds,
          categoryIds: filter.categoryIds,
          minAmount: filter.minAmount,
          maxAmount: filter.maxAmount,
          limit: normalizedKeyword.isEmpty ? limit : null,
        )
        .map((rows) {
      var list = rows.map(TransactionMapper.fromRow).toList();
      if (normalizedKeyword.isNotEmpty) {
        list = list
            .where((tx) => _matchesKeyword(tx, normalizedKeyword, categoryNamesById))
            .toList();
        if (limit != null && list.length > limit) {
          list = list.take(limit).toList();
        }
      }
      return list;
    });
  }

  bool _matchesKeyword(
    TransactionModel tx,
    String normalizedKeyword,
    Map<String, String> categoryNamesById,
  ) {
    final noteNormalized = normalizeVietnamese(tx.note ?? '');
    if (noteNormalized.contains(normalizedKeyword)) return true;

    final categoryName = tx.categoryId == null
        ? ''
        : (categoryNamesById[tx.categoryId!] ?? '');
    final catNormalized = normalizeVietnamese(categoryName);
    return catNormalized.contains(normalizedKeyword);
  }

  @override
  Stream<TransactionModel?> watchTransactionById(String id) {
    return _db.transactionsDao
        .watchById(id)
        .map((row) => row == null ? null : TransactionMapper.fromRow(row));
  }

  @override
  Future<Result<TransactionModel>> createTransaction({
    required TransactionType type,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
    TransactionSource source = TransactionSource.manual,
    String? recurringRuleId,
  }) async {
    try {
      final normalizedNote = _normalizeNote(note);
      final validationError = _validateCommon(
        amount: amount,
        occurredAt: occurredAt,
        note: normalizedNote,
      );
      if (validationError != null) {
        return Result.failure(validationError);
      }

      final created = await _db.transaction(() async {
        // Kiểm tra ví nguồn tồn tại và đang hoạt động khi tạo mới.
        final sourceWallet = await _db.walletsDao.getById(walletId);
        if (sourceWallet == null || sourceWallet.deletedAt != null) {
          throw const AppException(
            message: 'Ví đã chọn không tồn tại.',
            type: AppErrorType.validation,
          );
        }
        if (sourceWallet.isArchived) {
          throw const AppException(
            message: 'Không thể tạo giao dịch mới với ví đã lưu trữ.',
            type: AppErrorType.validation,
          );
        }

        String? finalToWalletId;
        String? finalCategoryId;

        if (type == TransactionType.transfer) {
          if (toWalletId == null || toWalletId.isEmpty) {
            throw const AppException(
              message: 'Vui lòng chọn ví đích.',
              type: AppErrorType.validation,
            );
          }
          if (toWalletId == walletId) {
            throw const AppException(
              message: 'Ví đích phải khác ví nguồn.',
              type: AppErrorType.validation,
            );
          }
          final targetWallet = await _db.walletsDao.getById(toWalletId);
          if (targetWallet == null || targetWallet.deletedAt != null) {
            throw const AppException(
              message: 'Ví đích không tồn tại.',
              type: AppErrorType.validation,
            );
          }
          if (targetWallet.isArchived) {
            throw const AppException(
              message: 'Không thể chuyển khoản tới ví đã lưu trữ.',
              type: AppErrorType.validation,
            );
          }
          finalToWalletId = toWalletId;
          finalCategoryId = null;
        } else {
          if (categoryId == null || categoryId.isEmpty) {
            throw const AppException(
              message: 'Vui lòng chọn danh mục.',
              type: AppErrorType.validation,
            );
          }
          final category = await _db.categoriesDao.getById(categoryId);
          if (category == null || category.deletedAt != null) {
            throw const AppException(
              message: 'Danh mục đã chọn không tồn tại.',
              type: AppErrorType.validation,
            );
          }
          if (category.isArchived) {
            throw const AppException(
              message: 'Không thể tạo giao dịch mới với danh mục đã lưu trữ.',
              type: AppErrorType.validation,
            );
          }
          if (category.type != type.dbValue) {
            throw const AppException(
              message: 'Danh mục không khớp loại giao dịch.',
              type: AppErrorType.validation,
            );
          }
          finalToWalletId = null;
          finalCategoryId = categoryId;
        }

        final nowUtc = DateTime.now().toUtc();
        final id = UuidGenerator.v4();
        final companion = TransactionMapper.toInsertCompanion(
          id: id,
          userId: _currentUserIdGetter?.call(),
          type: type,
          amount: amount,
          walletId: walletId,
          toWalletId: finalToWalletId,
          categoryId: finalCategoryId,
          note: normalizedNote,
          occurredAt: occurredAt,
          attachmentPath: attachmentPath,
          source: source,
          recurringRuleId: recurringRuleId,
          nowUtc: nowUtc,
        );

        await _db.transactionsDao.insertTransaction(companion);

        // Lưu ví / danh mục dùng gần nhất (6 khóa riêng theo loại giao dịch).
        await _db.appSettingsDao.setValue(_lastWalletKey(type), walletId);
        final secondaryValue =
            type == TransactionType.transfer ? finalToWalletId : finalCategoryId;
        if (secondaryValue != null) {
          await _db.appSettingsDao.setValue(
            _lastSecondaryKey(type),
            secondaryValue,
          );
        }

        final inserted = await _db.transactionsDao.getById(id);
        return TransactionMapper.fromRow(inserted!);
      });

      return Result.success(created);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<TransactionModel>> updateTransaction({
    required String id,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    required DateTime occurredAt,
    String? note,
    String? attachmentPath,
  }) async {
    try {
      final normalizedNote = _normalizeNote(note);
      final validationError = _validateCommon(
        amount: amount,
        occurredAt: occurredAt,
        note: normalizedNote,
      );
      if (validationError != null) {
        return Result.failure(validationError);
      }

      final updated = await _db.transaction(() async {
        final existing = await _db.transactionsDao.getById(id);
        if (existing == null || existing.deletedAt != null) {
          throw const AppException(
            message: 'Giao dịch không tồn tại hoặc đã bị xóa.',
            type: AppErrorType.validation,
          );
        }

        final type = TransactionType.fromDbValue(existing.type);

        // Nếu giữ nguyên ví cũ (kể cả đã lưu trữ), cho phép lưu.
        final sourceWallet = await _db.walletsDao.getById(walletId);
        if (sourceWallet == null || sourceWallet.deletedAt != null) {
          throw const AppException(
            message: 'Ví đã chọn không tồn tại.',
            type: AppErrorType.validation,
          );
        }
        if (sourceWallet.isArchived && walletId != existing.walletId) {
          throw const AppException(
            message: 'Không thể đổi sang ví đã lưu trữ.',
            type: AppErrorType.validation,
          );
        }

        String? finalToWalletId;
        String? finalCategoryId;

        if (type == TransactionType.transfer) {
          if (toWalletId == null || toWalletId.isEmpty) {
            throw const AppException(
              message: 'Vui lòng chọn ví đích.',
              type: AppErrorType.validation,
            );
          }
          if (toWalletId == walletId) {
            throw const AppException(
              message: 'Ví đích phải khác ví nguồn.',
              type: AppErrorType.validation,
            );
          }
          final targetWallet = await _db.walletsDao.getById(toWalletId);
          if (targetWallet == null || targetWallet.deletedAt != null) {
            throw const AppException(
              message: 'Ví đích không tồn tại.',
              type: AppErrorType.validation,
            );
          }
          if (targetWallet.isArchived && toWalletId != existing.toWalletId) {
            throw const AppException(
              message: 'Không thể đổi sang ví đích đã lưu trữ.',
              type: AppErrorType.validation,
            );
          }
          finalToWalletId = toWalletId;
          finalCategoryId = null;
        } else {
          if (categoryId == null || categoryId.isEmpty) {
            throw const AppException(
              message: 'Vui lòng chọn danh mục.',
              type: AppErrorType.validation,
            );
          }
          final category = await _db.categoriesDao.getById(categoryId);
          if (category == null || category.deletedAt != null) {
            throw const AppException(
              message: 'Danh mục đã chọn không tồn tại.',
              type: AppErrorType.validation,
            );
          }
          if (category.isArchived && categoryId != existing.categoryId) {
            throw const AppException(
              message: 'Không thể đổi sang danh mục đã lưu trữ.',
              type: AppErrorType.validation,
            );
          }
          if (category.type != existing.type) {
            throw const AppException(
              message: 'Không thể đổi loại giao dịch khi chỉnh sửa.',
              type: AppErrorType.validation,
            );
          }
          finalToWalletId = null;
          finalCategoryId = categoryId;
        }

        final nowUtc = DateTime.now().toUtc();
        final companion = TransactionMapper.toUpdateCompanion(
          existing: existing,
          amount: amount,
          walletId: walletId,
          toWalletId: finalToWalletId,
          categoryId: finalCategoryId,
          note: normalizedNote,
          occurredAt: occurredAt,
          attachmentPath: attachmentPath,
          nowUtc: nowUtc,
        );

        await _db.transactionsDao.updateTransaction(companion);
        final saved = await _db.transactionsDao.getById(id);
        return TransactionMapper.fromRow(saved!);
      });

      return Result.success(updated);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<void>> deleteTransaction(String id) async {
    try {
      await _db.transaction(() async {
        final existing = await _db.transactionsDao.getById(id);
        if (existing == null || existing.deletedAt != null) {
          throw const AppException(
            message: 'Giao dịch không tồn tại hoặc đã bị xóa.',
            type: AppErrorType.validation,
          );
        }
        // Soft delete: giữ nguyên `attachmentPath` và file ảnh trên đĩa
        // để bảo toàn dữ liệu khi đồng bộ / khôi phục ở module `001`.
        await _db.transactionsDao.softDelete(id);
      });
      return const Result.success(null);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<LastUsedSelection?> getLastUsedSelection(TransactionType type) async {
    final walletId = await _db.appSettingsDao.getValue(_lastWalletKey(type));
    if (walletId == null || walletId.isEmpty) {
      return null;
    }
    final secondaryId =
        await _db.appSettingsDao.getValue(_lastSecondaryKey(type));
    return LastUsedSelection(
      walletId: walletId,
      secondaryId:
          (secondaryId == null || secondaryId.isEmpty) ? null : secondaryId,
    );
  }

  // ---- Reporting APIs cho 020, 021, 022 ----

  @override
  Stream<TransactionSummary> watchSummary({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  }) {
    return _db.transactionsDao
        .watchByDateRange(
          startUtc: start.toUtc(),
          endUtc: end.toUtc(),
          walletIds: walletIds,
        )
        .map(
          (rows) => computeTransactionSummary(
            rows.map(TransactionMapper.fromRow).toList(),
          ),
        );
  }

  @override
  Stream<List<CategoryExpenseTotal>> watchCategoryTotalsByType({
    required DateTime start,
    required DateTime end,
    required TransactionType type,
    Set<String> walletIds = const {},
  }) {
    if (type == TransactionType.transfer) {
      return Stream.value(const []);
    }
    return _db.transactionsDao
        .watchByDateRange(
          startUtc: start.toUtc(),
          endUtc: end.toUtc(),
          walletIds: walletIds,
          types: {type.dbValue},
        )
        .map(
          (rows) => aggregateCategoryTotalsByType(
            rows.map(TransactionMapper.fromRow).toList(),
            type: type,
          ),
        );
  }

  @override
  Stream<List<CategoryExpenseTotal>> watchExpenseTotalsByCategory({
    required DateTime start,
    required DateTime end,
    Set<String> walletIds = const {},
  }) =>
      watchCategoryTotalsByType(
        start: start,
        end: end,
        type: TransactionType.expense,
        walletIds: walletIds,
      );

  @override
  Stream<List<CashFlowBucket>> watchCashFlowBuckets({
    required DateTime start,
    required DateTime end,
    required TimeGranularity granularity,
    Set<String> walletIds = const {},
  }) {
    return _db.transactionsDao
        .watchByDateRange(
          startUtc: start.toUtc(),
          endUtc: end.toUtc(),
          walletIds: walletIds,
        )
        .map(
          (rows) => aggregateCashFlowBuckets(
            rows.map(TransactionMapper.fromRow).toList(),
            granularity: granularity,
          ),
        );
  }

  @override
  Stream<List<TransactionModel>> watchTopExpenses({
    required DateTime start,
    required DateTime end,
    int limit = 5,
    Set<String> walletIds = const {},
  }) {
    return _db.transactionsDao
        .watchByDateRange(
          startUtc: start.toUtc(),
          endUtc: end.toUtc(),
          walletIds: walletIds,
          types: const {'expense'},
        )
        .map(
          (rows) => pickTopExpenses(
            rows.map(TransactionMapper.fromRow).toList(),
            limit: limit,
          ),
        );
  }

  @override
  Stream<List<TransactionModel>> watchRecentTransactions({int limit = 5}) {
    return _db.transactionsDao
        .watchFiltered(limit: limit)
        .map((rows) => rows.map(TransactionMapper.fromRow).toList());
  }

  String? _normalizeNote(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  AppException? _validateCommon({
    required int amount,
    required DateTime occurredAt,
    String? note,
  }) {
    if (amount < TransactionConstraints.minAmount) {
      return const AppException(
        message: 'Số tiền phải lớn hơn 0.',
        type: AppErrorType.validation,
      );
    }
    if (amount > TransactionConstraints.maxAmount) {
      return const AppException(
        message: 'Số tiền vượt quá giới hạn 999.999.999.999 ₫.',
        type: AppErrorType.validation,
      );
    }
    final nowLocal = DateTime.now().toLocal();
    final endOfToday = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
      23,
      59,
      59,
      999,
    );
    if (occurredAt.toLocal().isAfter(endOfToday)) {
      return const AppException(
        message: 'Không thể chọn ngày trong tương lai.',
        type: AppErrorType.validation,
      );
    }
    if (note != null && note.length > TransactionConstraints.maxNoteLength) {
      return const AppException(
        message: 'Ghi chú không được vượt quá 200 ký tự.',
        type: AppErrorType.validation,
      );
    }
    return null;
  }
}

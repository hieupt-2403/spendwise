import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/uuid_generator.dart';
import '../domain/split_bill_model.dart';
import '../domain/split_bill_repository.dart';

class DriftSplitBillRepository implements SplitBillRepository {
  DriftSplitBillRepository(this._db);

  final AppDatabase _db;

  SplitBillModel _mapBill(SplitBill row) => SplitBillModel(
        id: row.id,
        title: row.title,
        totalAmount: row.totalAmount,
        occurredAt: row.occurredAt,
        note: row.note,
        transactionId: row.transactionId,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
        deletedAt: row.deletedAt,
      );

  SplitBillParticipantModel _mapParticipant(SplitBillParticipant row) =>
      SplitBillParticipantModel(
        id: row.id,
        splitBillId: row.splitBillId,
        name: row.name,
        shareAmount: row.shareAmount,
        isPaid: row.isPaid,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
        deletedAt: row.deletedAt,
      );

  @override
  Stream<List<SplitBillModel>> watchSplitBills() {
    return _db.splitBillsDao
        .watchAll()
        .map((rows) => rows.map(_mapBill).toList());
  }

  @override
  Stream<SplitBillModel?> watchSplitBillById(String id) {
    return _db.splitBillsDao
        .watchById(id)
        .map((row) => row == null ? null : _mapBill(row));
  }

  @override
  Stream<List<SplitBillParticipantModel>> watchParticipants(String billId) {
    return _db.splitBillsDao
        .watchParticipants(billId)
        .map((rows) => rows.map(_mapParticipant).toList());
  }

  @override
  Future<Result<SplitBillModel>> createSplitBill({
    required String title,
    required int totalAmount,
    required DateTime occurredAt,
    String? note,
    required List<SplitBillParticipantInput> participants,
  }) async {
    try {
      final trimmedTitle = title.trim();
      if (trimmedTitle.isEmpty ||
          trimmedTitle.length > SplitBillConstraints.maxTitleLength) {
        return const Result.failure(
          AppException(
            message: 'Tên hóa đơn phải từ 1 đến 60 ký tự.',
            type: AppErrorType.validation,
          ),
        );
      }
      if (totalAmount < SplitBillConstraints.minAmount ||
          totalAmount > SplitBillConstraints.maxAmount) {
        return const Result.failure(
          AppException(
            message: 'Tổng tiền hóa đơn không hợp lệ.',
            type: AppErrorType.validation,
          ),
        );
      }
      if (participants.length < SplitBillConstraints.minParticipants) {
        return const Result.failure(
          AppException(
            message: 'Cần ít nhất 2 người tham gia chia hóa đơn.',
            type: AppErrorType.validation,
          ),
        );
      }

      var sumShares = 0;
      for (final p in participants) {
        if (p.name.trim().isEmpty) {
          return const Result.failure(
            AppException(
              message: 'Tên thành viên không được để trống.',
              type: AppErrorType.validation,
            ),
          );
        }
        if (p.shareAmount <= 0) {
          return const Result.failure(
            AppException(
              message: 'Số tiền chia cho mỗi người phải lớn hơn 0.',
              type: AppErrorType.validation,
            ),
          );
        }
        sumShares += p.shareAmount;
      }

      if (sumShares != totalAmount) {
        return const Result.failure(
          AppException(
            message: 'Tổng phần chia của các thành viên phải bằng tổng hóa đơn.',
            type: AppErrorType.validation,
          ),
        );
      }

      final created = await _db.transaction(() async {
        final billId = UuidGenerator.v4();
        final nowUtc = DateTime.now().toUtc();
        final trimmedNote = note?.trim();

        await _db.splitBillsDao.insertSplitBill(
          SplitBillsCompanion.insert(
            id: billId,
            title: trimmedTitle,
            totalAmount: totalAmount,
            occurredAt: occurredAt.toUtc(),
            note: Value(
              (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
            ),
            createdAt: Value(nowUtc),
            updatedAt: Value(nowUtc),
            syncStatus: const Value(SyncStatus.pending),
          ),
        );

        for (final p in participants) {
          await _db.splitBillsDao.insertParticipant(
            SplitBillParticipantsCompanion.insert(
              id: UuidGenerator.v4(),
              splitBillId: billId,
              name: p.name.trim(),
              shareAmount: p.shareAmount,
              isPaid: Value(p.isPaid),
              createdAt: Value(nowUtc),
              updatedAt: Value(nowUtc),
              syncStatus: const Value(SyncStatus.pending),
            ),
          );
        }

        final saved = await _db.splitBillsDao.getById(billId);
        return _mapBill(saved!);
      });

      return Result.success(created);
    } on AppException catch (e) {
      return Result.failure(e);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<void>> toggleParticipantPaid({
    required String participantId,
    required bool isPaid,
  }) async {
    try {
      await _db.splitBillsDao.setParticipantPaid(
        id: participantId,
        isPaid: isPaid,
      );
      return const Result.success(null);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }

  @override
  Future<Result<void>> deleteSplitBill(String id) async {
    try {
      await _db.splitBillsDao.softDelete(id);
      return const Result.success(null);
    } catch (e) {
      return Result.failure(ErrorMapper.map(e));
    }
  }
}

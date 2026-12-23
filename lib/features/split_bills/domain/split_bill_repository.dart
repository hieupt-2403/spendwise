import '../../../core/errors/result.dart';
import 'split_bill_model.dart';

abstract interface class SplitBillRepository {
  Stream<List<SplitBillModel>> watchSplitBills();

  Stream<SplitBillModel?> watchSplitBillById(String id);

  Stream<List<SplitBillParticipantModel>> watchParticipants(String billId);

  Future<Result<SplitBillModel>> createSplitBill({
    required String title,
    required int totalAmount,
    required DateTime occurredAt,
    String? note,
    required List<SplitBillParticipantInput> participants,
  });

  Future<Result<void>> toggleParticipantPaid({
    required String participantId,
    required bool isPaid,
  });

  Future<Result<void>> deleteSplitBill(String id);
}

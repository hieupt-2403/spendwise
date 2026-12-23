import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/result.dart';
import '../../data/drift_split_bill_repository.dart';
import '../../domain/split_bill_model.dart';
import '../../domain/split_bill_repository.dart';

final splitBillRepositoryProvider = Provider<SplitBillRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftSplitBillRepository(db);
});

final splitBillsProvider = StreamProvider<List<SplitBillModel>>((ref) {
  return ref.watch(splitBillRepositoryProvider).watchSplitBills();
});

final splitBillByIdProvider =
    StreamProvider.family<SplitBillModel?, String>((ref, id) {
  return ref.watch(splitBillRepositoryProvider).watchSplitBillById(id);
});

final splitBillParticipantsProvider =
    StreamProvider.family<List<SplitBillParticipantModel>, String>(
  (ref, billId) {
    return ref.watch(splitBillRepositoryProvider).watchParticipants(billId);
  },
);

class SplitBillController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<Result<SplitBillModel>> createSplitBill({
    required String title,
    required int totalAmount,
    required DateTime occurredAt,
    String? note,
    required List<SplitBillParticipantInput> participants,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(splitBillRepositoryProvider).createSplitBill(
          title: title,
          totalAmount: totalAmount,
          occurredAt: occurredAt,
          note: note,
          participants: participants,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> toggleParticipantPaid({
    required String participantId,
    required bool isPaid,
  }) async {
    return ref.read(splitBillRepositoryProvider).toggleParticipantPaid(
          participantId: participantId,
          isPaid: isPaid,
        );
  }

  Future<Result<void>> deleteSplitBill(String id) async {
    state = const AsyncLoading();
    final result =
        await ref.read(splitBillRepositoryProvider).deleteSplitBill(id);
    state = const AsyncData(null);
    return result;
  }
}

final splitBillControllerProvider =
    AsyncNotifierProvider<SplitBillController, void>(
  SplitBillController.new,
);

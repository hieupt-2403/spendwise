import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/split_bills/data/drift_split_bill_repository.dart';
import 'package:spendwise/features/split_bills/domain/split_bill_model.dart';

void main() {
  late AppDatabase db;
  late DriftSplitBillRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftSplitBillRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('splitEquallyVnd chia đều chính xác cả phần dư', () {
    final shares = splitEquallyVnd(100000, 3);
    expect(shares, [33334, 33333, 33333]);
    expect(shares.fold(0, (a, b) => a + b), 100000);
  });

  test('tạo hóa đơn, đánh dấu đã trả và xóa mềm', () async {
    final shares = splitEquallyVnd(300000, 3);
    final created = await repo.createSplitBill(
      title: 'Ăn lẩu tối thứ 6',
      totalAmount: 300000,
      occurredAt: DateTime(2026, 12, 23),
      participants: [
        SplitBillParticipantInput(
          name: 'Tôi',
          shareAmount: shares[0],
          isPaid: true,
        ),
        SplitBillParticipantInput(name: 'An', shareAmount: shares[1]),
        SplitBillParticipantInput(name: 'Bình', shareAmount: shares[2]),
      ],
    );
    expect(created.isSuccess, isTrue);
    final billId = created.dataOrNull!.id;

    final participants = await repo.watchParticipants(billId).first;
    expect(participants.length, 3);

    final an = participants.firstWhere((p) => p.name == 'An');
    expect(an.isPaid, isFalse);

    await repo.toggleParticipantPaid(participantId: an.id, isPaid: true);
    final updated = await repo.watchParticipants(billId).first;
    expect(updated.firstWhere((p) => p.name == 'An').isPaid, isTrue);

    await repo.deleteSplitBill(billId);
    final bills = await repo.watchSplitBills().first;
    expect(bills, isEmpty);
  });
}

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/goals/data/drift_goal_repository.dart';
import 'package:spendwise/features/wallets/data/drift_wallet_repository.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  late AppDatabase db;
  late DriftGoalRepository goalRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    goalRepo = DriftGoalRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('tạo mục tiêu, nạp tiền đạt 100% tự hoàn thành và hoàn lại khi xóa đóng góp',
      () async {
    // Chặn tên rỗng và số tiền <= 0
    final badName = await goalRepo.createGoal(
      name: '   ',
      targetAmount: 5000000,
      iconKey: 'savings',
      colorHex: '#0F766E',
    );
    expect(badName.isFailure, isTrue);

    final badAmount = await goalRepo.createGoal(
      name: 'Mua laptop',
      targetAmount: 0,
      iconKey: 'savings',
      colorHex: '#0F766E',
    );
    expect(badAmount.isFailure, isTrue);

    final created = await goalRepo.createGoal(
      name: 'Mua laptop',
      targetAmount: 20000000,
      iconKey: 'savings',
      colorHex: '#0F766E',
    );
    expect(created.isSuccess, isTrue);
    final goalId = created.dataOrNull!.id;

    // Nạp lần 1: 15tr (75%)
    final c1 = await goalRepo.addContribution(
      goalId: goalId,
      amount: 15000000,
      contributedAt: DateTime(2026, 12, 10),
    );
    expect(c1.isSuccess, isTrue);

    var current = await goalRepo.watchGoalById(goalId).first;
    expect(current!.currentAmount, 15000000);
    expect(current.isCompleted, isFalse);

    // Nạp lần 2: 5tr (100%) -> tự động isCompleted = true
    final c2 = await goalRepo.addContribution(
      goalId: goalId,
      amount: 5000000,
      contributedAt: DateTime(2026, 12, 20),
    );
    expect(c2.isSuccess, isTrue);

    current = await goalRepo.watchGoalById(goalId).first;
    expect(current!.currentAmount, 20000000);
    expect(current.isCompleted, isTrue);

    // Xóa mềm khoản nạp 5tr -> current quay về 15tr, isCompleted = false
    final del = await goalRepo.deleteContribution(c2.dataOrNull!.id);
    expect(del.isSuccess, isTrue);

    current = await goalRepo.watchGoalById(goalId).first;
    expect(current!.currentAmount, 15000000);
    expect(current.isCompleted, isFalse);

    // Sửa mục tiêu xuống 10tr -> tự đánh dấu hoàn thành lại
    final upd = await goalRepo.updateGoal(
      id: goalId,
      name: 'Mua laptop',
      targetAmount: 10000000,
      iconKey: 'savings',
      colorHex: '#0F766E',
    );
    expect(upd.dataOrNull!.isCompleted, isTrue);
  });

  test('chặn nạp vượt số dư ví nguồn, trừ tiền ví khi nạp và hoàn lại khi xóa',
      () async {
    final walletRepo = DriftWalletRepository(db);
    final wallet = (await walletRepo.createWallet(
      name: 'Ví tiền mặt',
      type: WalletType.cash,
      initialBalance: 100000,
      colorHex: '#0F766E',
      iconKey: 'payments',
    ))
        .dataOrNull!;

    final goal = (await goalRepo.createGoal(
      name: 'Quỹ dự phòng',
      targetAmount: 2000000,
      iconKey: 'savings',
      colorHex: '#0F766E',
    ))
        .dataOrNull!;

    // Ví chỉ có 100k -> nạp 1 triệu phải bị chặn.
    final tooLarge = await goalRepo.addContribution(
      goalId: goal.id,
      walletId: wallet.id,
      amount: 1000000,
      contributedAt: DateTime(2026, 12, 23),
    );
    expect(tooLarge.isFailure, isTrue);
    expect(await db.walletsDao.computeBalance(wallet.id), 100000);

    // Nạp 60k -> thành công, ví còn 40k (kiểm tra cả computeBalance và reactive stream).
    final ok = await goalRepo.addContribution(
      goalId: goal.id,
      walletId: wallet.id,
      amount: 60000,
      contributedAt: DateTime(2026, 12, 23),
    );
    expect(ok.isSuccess, isTrue);
    expect(await db.walletsDao.computeBalance(wallet.id), 40000);
    final watchedAfterDeposit =
        await walletRepo.watchWalletById(wallet.id).first;
    expect(watchedAfterDeposit!.currentBalance, 40000);

    // Xóa mềm khoản nạp 60k -> ví được hoàn lại đủ 100k.
    final del = await goalRepo.deleteContribution(ok.dataOrNull!.id);
    expect(del.isSuccess, isTrue);
    expect(await db.walletsDao.computeBalance(wallet.id), 100000);
    final watchedAfterDelete =
        await walletRepo.watchWalletById(wallet.id).first;
    expect(watchedAfterDelete!.currentBalance, 100000);
  });
}

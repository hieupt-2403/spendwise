import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/utils/uuid_generator.dart';
import 'package:spendwise/features/wallets/data/drift_wallet_repository.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  late AppDatabase db;
  late DriftWalletRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftWalletRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('DriftWalletRepository', () {
    test('tạo ví, chặn âm, chặn tên > 30 ký tự, chặn trùng tên và sửa số dư', () async {
      // Chặn số dư âm
      final negative = await repo.createWallet(
        name: 'Ví lỗi',
        type: WalletType.cash,
        initialBalance: -500000,
        colorHex: '#0F766E',
        iconKey: 'payments',
      );
      expect(negative.isFailure, isTrue);

      // Chặn tên > 30 ký tự
      final tooLong = await repo.createWallet(
        name: 'A' * 31,
        type: WalletType.cash,
        initialBalance: 0,
        colorHex: '#0F766E',
        iconKey: 'payments',
      );
      expect(tooLong.isFailure, isTrue);

      // Tạo ví hợp lệ đầu tiên (số dư 0)
      final created = await repo.createWallet(
        name: 'MB Bank',
        type: WalletType.bank,
        initialBalance: 0,
        colorHex: '#1D4ED8',
        iconKey: 'account_balance',
      );
      expect(created.isSuccess, isTrue);
      final wallet = created.dataOrNull!;

      // Chặn trùng tên (không phân biệt hoa/thường và khoảng trắng thừa)
      final duplicate = await repo.createWallet(
        name: '  mb bank  ',
        type: WalletType.eWallet,
        initialBalance: 100000,
        colorHex: '#0F766E',
        iconKey: 'account_balance_wallet',
      );
      expect(duplicate.isFailure, isTrue);

      // Sửa số dư ban đầu
      final updated = await repo.updateWallet(
        id: wallet.id,
        name: 'MB Bank Chính',
        type: WalletType.bank,
        initialBalance: 6000000,
        colorHex: '#1D4ED8',
        iconKey: 'account_balance',
      );
      expect(updated.isSuccess, isTrue);
      expect(updated.dataOrNull!.initialBalance, 6000000);
    });

    test('chặn vượt quá 20 ví đang hoạt động', () async {
      for (var i = 1; i <= 20; i++) {
        final res = await repo.createWallet(
          name: 'Ví $i',
          type: WalletType.cash,
          initialBalance: 100000,
          colorHex: '#0F766E',
          iconKey: 'payments',
        );
        expect(res.isSuccess, isTrue);
      }

      final overflow = await repo.createWallet(
        name: 'Ví 21',
        type: WalletType.cash,
        initialBalance: 0,
        colorHex: '#0F766E',
        iconKey: 'payments',
      );
      expect(overflow.isFailure, isTrue);
    });

    test('lưu trữ, khôi phục, chặn đổi loại/xóa ví có giao dịch và kéo thả sắp xếp', () async {
      final w1 = (await repo.createWallet(
        name: 'Ví A',
        type: WalletType.cash,
        initialBalance: 500000,
        colorHex: '#0F766E',
        iconKey: 'payments',
      ))
          .dataOrNull!;
      final w2 = (await repo.createWallet(
        name: 'Ví B',
        type: WalletType.bank,
        initialBalance: 2000000,
        colorHex: '#0369A1',
        iconKey: 'account_balance',
      ))
          .dataOrNull!;
      final w3 = (await repo.createWallet(
        name: 'Ví C',
        type: WalletType.eWallet,
        initialBalance: 1000000,
        colorHex: '#7C3AED',
        iconKey: 'account_balance_wallet',
      ))
          .dataOrNull!;

      // Kéo thả: C, A, B
      final reorder = await repo.reorderWallets([w3.id, w1.id, w2.id]);
      expect(reorder.isSuccess, isTrue);
      final ordered = await repo.watchActiveWallets().first;
      expect(ordered.map((e) => e.wallet.id).toList(), [w3.id, w1.id, w2.id]);

      // Thêm giao dịch vào Ví B
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: UuidGenerator.v4(),
          type: 'expense',
          amount: 200000,
          walletId: w2.id,
          categoryId: const Value('00000000-0000-4000-8000-000000000001'),
          occurredAt: DateTime(2026, 12, 23),
        ),
      );

      // Chặn đổi loại ví đã có giao dịch
      final changeType = await repo.updateWallet(
        id: w2.id,
        name: w2.name,
        type: WalletType.cash,
        initialBalance: w2.initialBalance,
        colorHex: w2.colorHex,
        iconKey: w2.iconKey,
      );
      expect(changeType.isFailure, isTrue);

      // Chặn xóa ví đã có giao dịch
      final deleteUsed = await repo.deleteWallet(w2.id);
      expect(deleteUsed.isFailure, isTrue);

      // Lưu trữ Ví B -> không còn trong danh sách active
      expect((await repo.archiveWallet(w2.id)).isSuccess, isTrue);
      final activeAfterArchive = await repo.watchActiveWallets().first;
      expect(activeAfterArchive.length, 2);

      // Tạo ví mới trùng tên Ví B (được phép vì Ví B đã lưu trữ)
      final dupNameActive = await repo.createWallet(
        name: 'Ví B',
        type: WalletType.cash,
        initialBalance: 0,
        colorHex: '#0F766E',
        iconKey: 'payments',
      );
      expect(dupNameActive.isSuccess, isTrue);

      // Khôi phục Ví B -> bị chặn vì trùng tên với ví active vừa tạo
      final restoreDup = await repo.restoreWallet(w2.id);
      expect(restoreDup.isFailure, isTrue);

      // Xóa mềm Ví A (chưa có giao dịch) -> thành công
      expect((await repo.deleteWallet(w1.id)).isSuccess, isTrue);
    });
  });
}

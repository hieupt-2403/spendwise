import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/wallets/domain/wallet_balance_calculator.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  WalletModel buildWallet({
    required String id,
    int initialBalance = 0,
    bool isArchived = false,
  }) {
    final now = DateTime(2026, 12, 23);
    return WalletModel(
      id: id,
      userId: null,
      name: id,
      type: WalletType.cash,
      initialBalance: initialBalance,
      colorHex: '#0F766E',
      iconKey: 'payments',
      isArchived: isArchived,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('wallet_balance_calculator (Pure Functions)', () {
    test('tính đúng số dư ví với thu, chi, chuyển khoản và bỏ qua soft delete', () {
      const txs = [
        WalletTransactionEntry(type: 'income', amount: 2000000, walletId: 'bank'),
        WalletTransactionEntry(type: 'expense', amount: 300000, walletId: 'bank'),
        WalletTransactionEntry(
          type: 'transfer',
          amount: 500000,
          walletId: 'bank',
          toWalletId: 'cash',
        ),
        WalletTransactionEntry(
          type: 'expense',
          amount: 999999,
          walletId: 'bank',
          isDeleted: true,
        ),
      ];

      final bankBalance = calculateWalletBalance(
        initialBalance: 5000000,
        walletId: 'bank',
        transactions: txs,
      );
      final cashBalance = calculateWalletBalance(
        initialBalance: 1000000,
        walletId: 'cash',
        transactions: txs,
      );

      expect(bankBalance, 6200000);
      expect(cashBalance, 1500000);
    });

    test('cho phép số dư hiện tại âm khi chi vượt quá số dư', () {
      const txs = [
        WalletTransactionEntry(type: 'expense', amount: 750000, walletId: 'cash'),
      ];

      final balance = calculateWalletBalance(
        initialBalance: 200000,
        walletId: 'cash',
        transactions: txs,
      );

      expect(balance, -550000);
    });

    test('xử lý chính xác số dư hàng chục tỷ VND và tổng tài sản loại ví đã lưu trữ', () {
      final w1 = WalletWithBalance(
        wallet: buildWallet(id: 'bank', initialBalance: 12000000000),
        currentBalance: 12500000000,
        hasTransactions: true,
      );
      final w2 = WalletWithBalance(
        wallet: buildWallet(id: 'cash', initialBalance: 500000000),
        currentBalance: 500000000,
        hasTransactions: false,
      );
      final wArchived = WalletWithBalance(
        wallet: buildWallet(id: 'old', isArchived: true),
        currentBalance: 9000000000,
        hasTransactions: true,
      );

      expect(calculateTotalAssets([w1, w2, wArchived]), 13000000000);
    });

    test('chuyển khoản nội bộ không làm thay đổi tổng tài sản', () {
      const txs = [
        WalletTransactionEntry(
          type: 'transfer',
          amount: 1500000,
          walletId: 'bank',
          toWalletId: 'cash',
        ),
      ];

      final bankBalance = calculateWalletBalance(
        initialBalance: 5000000,
        walletId: 'bank',
        transactions: txs,
      );
      final cashBalance = calculateWalletBalance(
        initialBalance: 1000000,
        walletId: 'cash',
        transactions: txs,
      );

      final total = calculateTotalAssets([
        WalletWithBalance(
          wallet: buildWallet(id: 'bank'),
          currentBalance: bankBalance,
          hasTransactions: true,
        ),
        WalletWithBalance(
          wallet: buildWallet(id: 'cash'),
          currentBalance: cashBalance,
          hasTransactions: true,
        ),
      ]);

      expect(total, 6000000);
    });
  });
}

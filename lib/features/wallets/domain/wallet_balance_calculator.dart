import 'wallet_model.dart';

/// Tính số dư hiện tại của một ví theo đúng công thức trong `docs/db-schema.md`:
/// `initialBalance + income - expense - transferOut + transferIn` (chỉ tính giao dịch chưa xóa mềm).
///
/// Cho phép trả về số âm (chi vượt số dư).
int calculateWalletBalance({
  required int initialBalance,
  required String walletId,
  required Iterable<WalletTransactionEntry> transactions,
}) {
  var balance = initialBalance;
  for (final tx in transactions) {
    if (tx.isDeleted) continue;
    switch (tx.type) {
      case 'income':
        if (tx.walletId == walletId) {
          balance += tx.amount;
        }
      case 'expense':
        if (tx.walletId == walletId) {
          balance -= tx.amount;
        }
      case 'transfer':
        if (tx.walletId == walletId) {
          balance -= tx.amount;
        }
        if (tx.toWalletId == walletId) {
          balance += tx.amount;
        }
    }
  }
  return balance;
}

/// Kiểm tra ví có bất kỳ bản ghi giao dịch nào tham chiếu (kể cả đã soft delete).
bool walletHasAnyTransaction({
  required String walletId,
  required Iterable<WalletTransactionEntry> transactions,
}) {
  for (final tx in transactions) {
    if (tx.walletId == walletId || tx.toWalletId == walletId) {
      return true;
    }
  }
  return false;
}

/// Tính Tổng tài sản: chỉ cộng số dư các ví chưa lưu trữ (`isArchived == false`) và chưa xóa mềm.
int calculateTotalAssets(Iterable<WalletWithBalance> wallets) {
  var total = 0;
  for (final item in wallets) {
    if (!item.wallet.isArchived && item.wallet.deletedAt == null) {
      total += item.currentBalance;
    }
  }
  return total;
}

import 'package:equatable/equatable.dart';

/// Loại ví tiền khớp CHECK constraint (`cash`, `bank`, `e_wallet`).
enum WalletType {
  cash('cash', 'Tiền mặt', 'payments'),
  bank('bank', 'Ngân hàng', 'account_balance'),
  eWallet('e_wallet', 'Ví điện tử', 'account_balance_wallet');

  const WalletType(this.dbValue, this.label, this.defaultIconKey);

  final String dbValue;
  final String label;
  final String defaultIconKey;

  static WalletType fromDb(String value) {
    for (final item in WalletType.values) {
      if (item.dbValue == value) return item;
    }
    return WalletType.cash;
  }
}

/// Hằng số ràng buộc nghiệp vụ cho Ví theo `specs/010-wallets-categories`.
abstract final class WalletConstraints {
  static const int maxActiveWallets = 20;
  static const int minNameLength = 1;
  static const int maxNameLength = 30;
  static const int minInitialBalance = 0;
  static const int maxInitialBalance = 999999999999;
}

/// Chuẩn hóa tên để kiểm tra trùng lặp (cắt khoảng trắng đầu/cuối, không phân biệt hoa/thường).
String normalizeEntityName(String raw) => raw.trim().toLowerCase();

/// Domain model cho bảng Drift `Wallets`.
class WalletModel extends Equatable {
  const WalletModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.colorHex,
    required this.iconKey,
    required this.isArchived,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String? userId;
  final String name;
  final WalletType type;
  final int initialBalance;
  final String colorHex;
  final String iconKey;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        type,
        initialBalance,
        colorHex,
        iconKey,
        isArchived,
        sortOrder,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

/// Projection tối thiểu của một giao dịch phục vụ tính toán số dư thuần.
class WalletTransactionEntry extends Equatable {
  const WalletTransactionEntry({
    required this.type,
    required this.amount,
    required this.walletId,
    this.toWalletId,
    this.isDeleted = false,
  });

  final String type;
  final int amount;
  final String walletId;
  final String? toWalletId;
  final bool isDeleted;

  @override
  List<Object?> get props => [type, amount, walletId, toWalletId, isDeleted];
}

/// Ví kèm số dư hiện tại được tính động và cờ kiểm tra có giao dịch liên kết hay không.
class WalletWithBalance extends Equatable {
  const WalletWithBalance({
    required this.wallet,
    required this.currentBalance,
    required this.hasTransactions,
  });

  final WalletModel wallet;
  final int currentBalance;
  final bool hasTransactions;

  @override
  List<Object?> get props => [wallet, currentBalance, hasTransactions];
}

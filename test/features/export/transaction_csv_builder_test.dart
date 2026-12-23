import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/export/domain/transaction_csv_builder.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

  test('xuất CSV có UTF-8 BOM và escape đúng dấu phẩy, ngoặc kép', () {
    final now = DateTime(2026, 12, 23, 10, 30);
    final wallet = WalletWithBalance(
      wallet: WalletModel(
        id: 'w1',
        userId: null,
        name: 'Tiền mặt',
        type: WalletType.cash,
        initialBalance: 0,
        colorHex: '#0F766E',
        iconKey: 'payments',
        isArchived: false,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      ),
      currentBalance: 0,
      hasTransactions: true,
    );
    final cat = CategoryModel(
      id: 'c1',
      userId: null,
      name: 'Ăn uống',
      type: CategoryType.expense,
      iconKey: 'restaurant',
      colorHex: '#C2410C',
      isDefault: true,
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
    final tx = TransactionModel(
      id: 'tx1',
      type: TransactionType.expense,
      amount: 55000,
      walletId: 'w1',
      categoryId: 'c1',
      note: 'Cơm trưa, "thêm trứng"',
      occurredAt: now,
      createdAt: now,
      updatedAt: now,
    );

    final csv = TransactionCsvBuilder.buildCsv(
      transactions: [tx],
      walletsById: {'w1': wallet},
      categoriesById: {'c1': cat},
    );

    expect(csv.startsWith(TransactionCsvBuilder.utf8Bom), isTrue);
    expect(csv.contains('Ngày giờ,Loại,Số tiền (VND),Ví,Ví đích,Danh mục,Ghi chú'), isTrue);
    expect(csv.contains('"Cơm trưa, ""thêm trứng"""'), isTrue);
    expect(csv.contains('55000'), isTrue);
  });
}

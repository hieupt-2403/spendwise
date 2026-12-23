import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/export/domain/transaction_html_report_builder.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
  });

  test('tạo báo cáo HTML trực quan có tổng thu/chi và escape HTML an toàn', () {
    final now = DateTime(2026, 12, 23, 20, 1);
    final wallet = WalletWithBalance(
      wallet: WalletModel(
        id: 'w1',
        userId: null,
        name: 'mbbank',
        type: WalletType.bank,
        initialBalance: 0,
        colorHex: '#0F766E',
        iconKey: 'account_balance',
        isArchived: false,
        sortOrder: 0,
        createdAt: now,
        updatedAt: now,
      ),
      currentBalance: 0,
      hasTransactions: true,
    );
    final catExpense = CategoryModel(
      id: 'c1',
      userId: null,
      name: 'Di chuyển',
      type: CategoryType.expense,
      iconKey: 'directions_car',
      colorHex: '#0369A1',
      isDefault: true,
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
    final txs = [
      TransactionModel(
        id: 'tx1',
        type: TransactionType.expense,
        amount: 100000,
        walletId: 'w1',
        categoryId: 'c1',
        note: '<script>alert(1)</script>',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      TransactionModel(
        id: 'tx2',
        type: TransactionType.income,
        amount: 500000,
        walletId: 'w1',
        categoryId: 'c1',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final html = TransactionHtmlReportBuilder.buildHtml(
      transactions: txs,
      walletsById: {'w1': wallet},
      categoriesById: {'c1': catExpense},
      generatedAt: now,
    );

    expect(html.contains('<!DOCTYPE html>'), isTrue);
    expect(html.contains('+500.000\u00A0₫'), isTrue);
    expect(html.contains('-100.000\u00A0₫'), isTrue);
    expect(html.contains('+400.000\u00A0₫'), isTrue);
    expect(html.contains('&lt;script&gt;alert(1)&lt;/script&gt;'), isTrue);
    expect(html.contains('<script>'), isFalse);
  });
}

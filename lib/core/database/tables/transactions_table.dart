import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'recurring_rules_table.dart';
import 'sync_columns.dart';
import 'wallets_table.dart';

/// Bảng giao dịch thu / chi / chuyển khoản giữa các ví.
class Transactions extends Table with SyncableTableMixin {
  TextColumn get type => text()();
  IntColumn get amount => integer()();
  @ReferenceName('outgoingTransactions')
  TextColumn get walletId => text().references(Wallets, #id)();
  @ReferenceName('incomingTransactions')
  TextColumn get toWalletId => text().nullable().references(Wallets, #id)();
  TextColumn get categoryId =>
      text().nullable().references(Categories, #id)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get attachmentPath => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get recurringRuleId =>
      text().nullable().references(RecurringRules, #id)();

  @override
  List<String> get customConstraints => [
        "CHECK (type IN ('income', 'expense', 'transfer'))",
        'CHECK (amount > 0)',
        "CHECK (source IN ('manual', 'ocr', 'nlp', 'recurring', 'voice'))",
        "CHECK ((type = 'transfer' AND to_wallet_id IS NOT NULL AND to_wallet_id <> wallet_id AND category_id IS NULL) OR (type IN ('income', 'expense') AND category_id IS NOT NULL AND to_wallet_id IS NULL))",
      ];
}

import 'package:drift/drift.dart';

import 'sync_columns.dart';
import 'transactions_table.dart';

/// Bảng hóa đơn chia tiền nhóm.
class SplitBills extends Table with SyncableTableMixin {
  TextColumn get title => text()();
  IntColumn get totalAmount => integer()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get note => text().nullable()();
  TextColumn get transactionId =>
      text().nullable().references(Transactions, #id)();

  @override
  List<String> get customConstraints => [
        'CHECK (total_amount > 0)',
      ];
}

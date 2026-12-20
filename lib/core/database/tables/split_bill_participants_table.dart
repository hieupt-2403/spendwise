import 'package:drift/drift.dart';

import 'split_bills_table.dart';
import 'sync_columns.dart';

/// Bảng thành viên tham gia chia hóa đơn.
class SplitBillParticipants extends Table with SyncableTableMixin {
  TextColumn get splitBillId => text().references(SplitBills, #id)();
  TextColumn get name => text()();
  IntColumn get shareAmount => integer()();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();

  @override
  List<String> get customConstraints => [
        'CHECK (share_amount > 0)',
      ];
}

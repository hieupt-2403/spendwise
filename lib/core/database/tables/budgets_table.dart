import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'db_converters.dart';
import 'sync_columns.dart';

/// Bảng ngân sách theo danh mục và chu kỳ (`monthly`).
class Budgets extends Table with SyncableTableMixin {
  TextColumn get categoryId => text().references(Categories, #id)();
  IntColumn get amountLimit => integer()();
  TextColumn get period => text().withDefault(const Constant('monthly'))();
  DateTimeColumn get startMonth => dateTime()();
  TextColumn get alertThresholds => text()
      .map(const IntListJsonConverter())
      .withDefault(const Constant('[80,100]'))();

  @override
  List<String> get customConstraints => [
        'CHECK (amount_limit > 0)',
        "CHECK (period IN ('monthly'))",
      ];
}

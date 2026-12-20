import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/recurring_rules_table.dart';
import '../tables/sync_columns.dart';

part 'recurring_rules_dao.g.dart';

@DriftAccessor(tables: [RecurringRules])
class RecurringRulesDao extends DatabaseAccessor<AppDatabase>
    with _$RecurringRulesDaoMixin {
  RecurringRulesDao(super.db);

  Stream<List<RecurringRule>> watchAll() {
    return (select(recurringRules)
          ..where((r) => r.deletedAt.isNull())
          ..orderBy([(r) => OrderingTerm.asc(r.nextRunAt)]))
        .watch();
  }

  Future<int> insertRule(RecurringRulesCompanion entry) {
    return into(recurringRules).insert(entry);
  }

  Future<bool> updateRule(RecurringRulesCompanion entry) {
    return update(recurringRules).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now();
    return (update(recurringRules)..where((r) => r.id.equals(id))).write(
      RecurringRulesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/budgets_table.dart';
import '../tables/sync_columns.dart';

part 'budgets_dao.g.dart';

@DriftAccessor(tables: [Budgets])
class BudgetsDao extends DatabaseAccessor<AppDatabase>
    with _$BudgetsDaoMixin {
  BudgetsDao(super.db);

  Stream<List<Budget>> watchAll() {
    return (select(budgets)
          ..where((b) => b.deletedAt.isNull())
          ..orderBy([(b) => OrderingTerm.desc(b.startMonth)]))
        .watch();
  }

  Future<int> insertBudget(BudgetsCompanion entry) {
    return into(budgets).insert(entry);
  }

  Future<bool> updateBudget(BudgetsCompanion entry) {
    return update(budgets).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now();
    return (update(budgets)..where((b) => b.id.equals(id))).write(
      BudgetsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

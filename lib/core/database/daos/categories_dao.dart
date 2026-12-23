import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories_table.dart';
import '../tables/sync_columns.dart';
import '../tables/transactions_table.dart';

part 'categories_dao.g.dart';

@DriftAccessor(tables: [Categories, Transactions])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.db);

  Stream<List<Category>> watchAll({
    String? type,
    bool includeArchived = false,
  }) {
    final query = select(categories)
      ..where((c) {
        Expression<bool> condition = c.deletedAt.isNull();
        if (!includeArchived) {
          condition = condition & c.isArchived.equals(false);
        }
        if (type != null) {
          condition = condition & c.type.equals(type);
        }
        return condition;
      })
      ..orderBy([
        (c) => OrderingTerm.asc(c.sortOrder),
        (c) => OrderingTerm.asc(c.name),
      ]);
    return query.watch();
  }

  Future<List<Category>> getAll() {
    return (select(categories)
          ..where((c) => c.deletedAt.isNull())
          ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
        .get();
  }

  Future<Category?> getById(String id) {
    return (select(categories)
          ..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
        .getSingleOrNull();
  }

  /// Kiểm tra danh mục có bất kỳ giao dịch nào liên kết (kể cả đã soft delete) để bảo toàn khóa ngoại.
  Future<bool> hasTransactions(String categoryId) async {
    final row = await (select(transactions)
          ..where((t) => t.categoryId.equals(categoryId))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  Future<int> archiveCategory(String id) {
    final now = DateTime.now();
    return (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        isArchived: const Value(true),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }

  Future<int> restoreCategory(String id) {
    final now = DateTime.now();
    return (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        isArchived: const Value(false),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }

  Future<int> insertCategory(CategoriesCompanion entry) {
    return into(categories).insert(entry);
  }

  Future<bool> updateCategory(CategoriesCompanion entry) {
    return update(categories).replace(entry);
  }

  Future<int> softDelete(String id) {
    final now = DateTime.now();
    return (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pending),
      ),
    );
  }
}

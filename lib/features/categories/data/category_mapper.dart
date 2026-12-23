import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';
import '../domain/category_model.dart';

/// Ánh xạ giữa bảng Drift (`Category` / `CategoriesCompanion`) và domain `CategoryModel`.
abstract final class CategoryMapper {
  static CategoryModel toDomain(Category row) {
    return CategoryModel(
      id: row.id,
      userId: row.userId,
      name: row.name,
      type: CategoryType.fromDb(row.type),
      iconKey: row.icon,
      colorHex: row.color,
      isDefault: row.isDefault,
      isArchived: row.isArchived,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }

  static CategoriesCompanion toCompanion(
    CategoryModel model, {
    SyncStatus syncStatus = SyncStatus.pending,
  }) {
    return CategoriesCompanion(
      id: Value(model.id),
      userId: Value(model.userId),
      name: Value(model.name),
      type: Value(model.type.dbValue),
      icon: Value(model.iconKey),
      color: Value(model.colorHex),
      isDefault: Value(model.isDefault),
      isArchived: Value(model.isArchived),
      sortOrder: Value(model.sortOrder),
      createdAt: Value(model.createdAt),
      updatedAt: Value(model.updatedAt),
      deletedAt: Value(model.deletedAt),
      syncStatus: Value(syncStatus),
    );
  }
}

import 'package:equatable/equatable.dart';

/// UUID cố định của 2 danh mục `"Khác"` mặc định (không thể ẩn, xóa hay đổi loại).
const String kDefaultOtherExpenseCategoryId =
    '00000000-0000-4000-8000-000000000010';
const String kDefaultOtherIncomeCategoryId =
    '00000000-0000-4000-8000-000000000011';

/// Loại danh mục thu/chi khớp CHECK constraint (`income`, `expense`).
enum CategoryType {
  expense('expense', 'Chi'),
  income('income', 'Thu');

  const CategoryType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static CategoryType fromDb(String value) {
    for (final item in CategoryType.values) {
      if (item.dbValue == value) return item;
    }
    return CategoryType.expense;
  }
}

/// Hằng số ràng buộc nghiệp vụ cho Danh mục theo `specs/010-wallets-categories`.
abstract final class CategoryConstraints {
  static const int minNameLength = 1;
  static const int maxNameLength = 24;
}

/// Chuẩn hóa tên danh mục để kiểm tra trùng lặp (trim + lowercase).
String normalizeCategoryName(String raw) => raw.trim().toLowerCase();

/// Domain model cho bảng Drift `Categories`.
class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorHex,
    required this.isDefault,
    required this.isArchived,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String? userId;
  final String name;
  final CategoryType type;
  final String iconKey;
  final String colorHex;
  final bool isDefault;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Danh mục `"Khác"` mặc định của Chi hoặc Thu: cấm ẩn, xóa và đổi loại.
  bool get isProtectedOther =>
      isDefault &&
      (id == kDefaultOtherExpenseCategoryId ||
          id == kDefaultOtherIncomeCategoryId);

  bool get canArchive => !isProtectedOther;

  bool get canDelete => !isDefault;

  /// Với danh mục tùy chỉnh, tầng repository kiểm tra thêm `!hasTransactions`.
  bool get canChangeType => !isDefault;

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        type,
        iconKey,
        colorHex,
        isDefault,
        isArchived,
        sortOrder,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

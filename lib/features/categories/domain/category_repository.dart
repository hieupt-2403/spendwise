import '../../../core/errors/result.dart';
import 'category_model.dart';

/// Contract công khai cho Quản lý Danh mục Thu/Chi (tái sử dụng bởi `011`, `020`).
abstract interface class CategoryRepository {
  /// Theo dõi danh mục đang hoạt động (tùy chọn lọc theo `type`).
  Stream<List<CategoryModel>> watchActiveCategories({CategoryType? type});

  /// Theo dõi danh mục đã lưu trữ/ẩn (tùy chọn lọc theo `type`).
  Stream<List<CategoryModel>> watchArchivedCategories({CategoryType? type});

  /// Theo dõi toàn bộ danh mục (gồm cả đã lưu trữ, trừ xóa mềm) phục vụ tra cứu lịch sử.
  Stream<List<CategoryModel>> watchAllCategories({bool includeArchived = true});

  /// Theo dõi chi tiết một danh mục theo `categoryId`.
  Stream<CategoryModel?> watchCategoryById(String categoryId);

  /// Kiểm tra danh mục có bất kỳ giao dịch nào liên kết (kể cả đã soft delete).
  Future<bool> hasTransactions(String categoryId);

  /// Tạo danh mục tùy chỉnh (tên 1–24 ký tự, không trùng trong cùng `type` ở danh mục active).
  Future<Result<CategoryModel>> createCategory({
    required String name,
    required CategoryType type,
    required String colorHex,
    required String iconKey,
  });

  /// Cập nhật danh mục (không cho đổi `type` của danh mục mặc định hoặc danh mục đã có giao dịch; kiểm tra trùng tên active).
  Future<Result<CategoryModel>> updateCategory({
    required String id,
    required String name,
    required String colorHex,
    required String iconKey,
    CategoryType? type,
  });

  /// Ẩn/lưu trữ danh mục (từ chối nếu là danh mục `"Khác"` mặc định của Chi hoặc Thu).
  Future<Result<void>> archiveCategory(String id);

  /// Khôi phục danh mục đã ẩn (từ chối nếu trùng tên với danh mục active cùng `type`).
  Future<Result<void>> restoreCategory(String id);

  /// Xóa mềm danh mục tùy chỉnh (từ chối nếu `isDefault == true` hoặc `hasTransactions == true`).
  Future<Result<void>> deleteCategory(String id);
}

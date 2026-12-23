import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/result.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/drift_category_repository.dart';
import '../../domain/category_model.dart';
import '../../domain/category_repository.dart';

/// Provider repository danh mục (dùng chung cho `010`, `011`, `020`).
final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftCategoryRepository(
    db,
    currentUserIdGetter: () => ref.read(currentUserIdProvider),
  );
});

/// Toàn bộ danh mục đang hoạt động (`011`, `020`).
final categoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  return ref.watch(categoryRepositoryProvider).watchActiveCategories();
});

/// Danh mục đang hoạt động loại `expense` (tab Chi, `020` ngân sách).
final expenseCategoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchActiveCategories(type: CategoryType.expense);
});

/// Danh mục đang hoạt động loại `income` (tab Thu, `011`).
final incomeCategoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchActiveCategories(type: CategoryType.income);
});

/// Danh mục đã lưu trữ/ẩn.
final archivedCategoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  return ref.watch(categoryRepositoryProvider).watchArchivedCategories();
});

/// Map `id -> CategoryModel` gồm **cả danh mục đã lưu trữ** (dùng cho `011`/`020` tránh N+1 query).
final allCategoriesMapProvider =
    Provider<AsyncValue<Map<String, CategoryModel>>>((ref) {
  final activeAsync = ref.watch(categoriesProvider);
  final archivedAsync = ref.watch(archivedCategoriesProvider);

  if (activeAsync.hasError) {
    return AsyncError(activeAsync.error!, activeAsync.stackTrace!);
  }
  if (archivedAsync.hasError) {
    return AsyncError(archivedAsync.error!, archivedAsync.stackTrace!);
  }
  if (!activeAsync.hasValue || !archivedAsync.hasValue) {
    return const AsyncLoading();
  }

  final map = <String, CategoryModel>{
    for (final item in activeAsync.value!) item.id: item,
    for (final item in archivedAsync.value!) item.id: item,
  };
  return AsyncData(map);
});

/// Chi tiết một danh mục theo `categoryId`.
final categoryByIdProvider =
    StreamProvider.family<CategoryModel?, String>((ref, categoryId) {
  return ref.watch(categoryRepositoryProvider).watchCategoryById(categoryId);
});

/// Controller thực thi các thao tác ghi cho Danh mục và luôn trả về [Result].
class CategoryController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<Result<CategoryModel>> createCategory({
    required String name,
    required CategoryType type,
    required String colorHex,
    required String iconKey,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(categoryRepositoryProvider).createCategory(
          name: name,
          type: type,
          colorHex: colorHex,
          iconKey: iconKey,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<CategoryModel>> updateCategory({
    required String id,
    required String name,
    required String colorHex,
    required String iconKey,
    CategoryType? type,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(categoryRepositoryProvider).updateCategory(
          id: id,
          name: name,
          colorHex: colorHex,
          iconKey: iconKey,
          type: type,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> archiveCategory(String id) async {
    state = const AsyncLoading();
    final result =
        await ref.read(categoryRepositoryProvider).archiveCategory(id);
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> restoreCategory(String id) async {
    state = const AsyncLoading();
    final result =
        await ref.read(categoryRepositoryProvider).restoreCategory(id);
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> deleteCategory(String id) async {
    state = const AsyncLoading();
    final result =
        await ref.read(categoryRepositoryProvider).deleteCategory(id);
    state = const AsyncData(null);
    return result;
  }
}

final categoryControllerProvider =
    AsyncNotifierProvider<CategoryController, void>(CategoryController.new);

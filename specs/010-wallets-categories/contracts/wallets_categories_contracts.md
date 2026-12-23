# Interface & Provider Contracts: `010-wallets-categories`

Tài liệu này định nghĩa các contract công khai mà tính năng **`011` (Transactions)**, **`020` (Budgets)** và **`021` (Goals)** sẽ tiêu thụ trực tiếp từ `lib/features/wallets/`, `lib/features/categories/` và `lib/shared/widgets/`.

---

## 1. Repository Contracts (tất cả thao tác trả về `Result<T>`, KHÔNG ném exception ra UI)

### 1.1. `WalletRepository` (`lib/features/wallets/domain/wallet_repository.dart`)

```dart
abstract interface class WalletRepository {
  /// Theo dõi danh sách ví đang hoạt động (chưa lưu trữ, chưa xóa mềm), sắp xếp theo `sortOrder`.
  Stream<List<WalletWithBalance>> watchActiveWallets();

  /// Theo dõi danh sách ví đã lưu trữ (chưa xóa mềm).
  Stream<List<WalletWithBalance>> watchArchivedWallets();

  /// Theo dõi chi tiết một ví kèm số dư và cờ `hasTransactions`.
  Stream<WalletWithBalance?> watchWalletById(String walletId);

  /// Tạo ví mới. Kiểm tra: tên 1–30 ký tự, không trùng ví active, số dư >= 0, tổng ví active < 20.
  Future<Result<WalletModel>> createWallet({
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  });

  /// Cập nhật ví. Nếu `hasTransactions == true` và `type` bị đổi -> `Result.failure(validation)`.
  Future<Result<WalletModel>> updateWallet({
    required String id,
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  });

  /// Lưu trữ (archive) ví: đặt `isArchived = true`, loại khỏi tổng tài sản.
  Future<Result<void>> archiveWallet(String id);

  /// Khôi phục ví: kiểm tra tổng ví active < 20 và không trùng tên với ví active.
  Future<Result<void>> restoreWallet(String id);

  /// Xóa mềm ví: CHỈ thành công khi ví chưa có bất kỳ giao dịch nào liên kết.
  Future<Result<void>> deleteWallet(String id);

  /// Cập nhật hàng loạt `sortOrder` theo thứ tự danh sách ID sau khi kéo thả.
  Future<Result<void>> reorderWallets(List<String> orderedWalletIds);
}
```

### 1.2. `CategoryRepository` (`lib/features/categories/domain/category_repository.dart`)

```dart
abstract interface class CategoryRepository {
  /// Theo dõi danh mục đang hoạt động (tùy chọn lọc theo `type`).
  Stream<List<CategoryModel>> watchActiveCategories({CategoryType? type});

  /// Theo dõi danh mục đã lưu trữ/ẩn (tùy chọn lọc theo `type`).
  Stream<List<CategoryModel>> watchArchivedCategories({CategoryType? type});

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
```

---

## 2. Public Riverpod Providers (Dùng chung cho `011`, `020`, `021`)

### 2.1. Wallets Providers (`lib/features/wallets/presentation/providers/wallet_providers.dart`)

| Provider | Kiểu trả về | Mô tả & Consumer |
| --- | --- | --- |
| `walletRepositoryProvider` | `Provider<WalletRepository>` | Cấp instance repository gắn với `appDatabaseProvider` |
| `walletsProvider` | `StreamProvider<List<WalletWithBalance>>` | Danh sách ví đang hoạt động kèm số dư (`011` dropdown chọn ví, màn Dashboard) |
| `archivedWalletsProvider` | `StreamProvider<List<WalletWithBalance>>` | Danh sách ví đã lưu trữ (mục Đã lưu trữ trong `010`) |
| `allWalletsMapProvider` | `Provider<AsyncValue<Map<String, WalletWithBalance>>>` | Map `id -> WalletWithBalance` gồm **cả ví đã lưu trữ** (để `011`/`020` hiển thị lịch sử giao dịch tránh N+1) |
| `walletByIdProvider` | `StreamProvider.family<WalletWithBalance?, String>` | Chi tiết một ví theo `walletId` (form sửa ví `010`, chi tiết `011`) |
| `walletBalanceProvider` | `StreamProvider.family<int, String>` | Số dư hiện tại (VND integer) của một ví (`walletId`) |
| `totalAssetsProvider` | `Provider<AsyncValue<int>>` | Tổng số dư của **chỉ các ví chưa lưu trữ** |
| `walletControllerProvider` | `AsyncNotifierProvider<WalletController, void>` | Thực thi `create`, `update`, `archive`, `restore`, `delete`, `reorder` và trả `Result<T>` |

### 2.2. Categories Providers (`lib/features/categories/presentation/providers/category_providers.dart`)

| Provider | Kiểu trả về | Mô tả & Consumer |
| --- | --- | --- |
| `categoryRepositoryProvider` | `Provider<CategoryRepository>` | Cấp instance repository gắn với `appDatabaseProvider` |
| `categoriesProvider` | `StreamProvider<List<CategoryModel>>` | Toàn bộ danh mục đang hoạt động (`011`, `020`) |
| `expenseCategoriesProvider` | `StreamProvider<List<CategoryModel>>` | Danh mục đang hoạt động loại `expense` (tab Chi, `020` ngân sách) |
| `incomeCategoriesProvider` | `StreamProvider<List<CategoryModel>>` | Danh mục đang hoạt động loại `income` (tab Thu, `011`) |
| `archivedCategoriesProvider` | `StreamProvider<List<CategoryModel>>` | Danh mục đã lưu trữ/ẩn (mục Đã lưu trữ trong `010`) |
| `allCategoriesMapProvider` | `Provider<AsyncValue<Map<String, CategoryModel>>>` | Map `id -> CategoryModel` gồm **cả danh mục đã lưu trữ** (để `011`/`020` hiển thị lịch sử giao dịch tránh N+1) |
| `categoryByIdProvider` | `StreamProvider.family<CategoryModel?, String>` | Chi tiết một danh mục theo `categoryId` |
| `categoryControllerProvider` | `AsyncNotifierProvider<CategoryController, void>` | Thực thi `create`, `update`, `archive`, `restore`, `delete` và trả `Result<T>` |

---

## 3. Shared Widget Contracts (`lib/shared/widgets/`)

Dành cho `010`, `011` và `021` tái sử dụng:

- **`AppIconRegistry`** (`lib/shared/widgets/app_icon_registry.dart`):
  - `static IconData resolve(String iconKey)` (fallback `Icons.category_rounded` nếu không khớp).
  - `static const List<AppIconOption> walletIcons`
  - `static const List<AppIconOption> categoryIcons`
- **`IconPicker`** (`lib/shared/widgets/icon_picker.dart`):
  - Props: `String selectedIconKey`, `List<AppIconOption> icons`, `ValueChanged<String> onSelected`, `String? accentColorHex`, `bool enabled`.
  - Vùng chạm mỗi ô `>= 48 x 48 dp`, hiển thị đúng Light/Dark mode.
- **`ColorPicker`** (`lib/shared/widgets/color_picker.dart`):
  - Props: `String selectedColorHex`, `ValueChanged<String> onSelected`, `bool enabled`.
  - Sử dụng bảng 12 màu từ `AppColors.lightChartPalette` (lưu HEX chuẩn) và đối chiếu sắc độ `AppSemanticColors.of(context).chartPalette` khi hiển thị.

---

## 4. Route Contracts (`lib/core/router/routes.dart`)

| Constant | Path | Screen | Ghi chú |
| --- | --- | --- | --- |
| `AppRoutes.wallets` | `/wallets` | `WalletsScreen` | Danh sách ví, Tổng tài sản, tab/lọc Đã lưu trữ, kéo thả sắp xếp |
| `AppRoutes.walletNew` | `/wallets/new` | `WalletFormScreen` | Tạo ví mới |
| `AppRoutes.walletEdit` | `/wallets/:id/edit` | `WalletFormScreen(walletId: id)` | Chỉnh sửa ví |
| `AppRoutes.categories` | `/categories` | `CategoriesScreen` | 2 tab `Chi` / `Thu` + bộ lọc `Đã lưu trữ` |
| `AppRoutes.categoryNew` | `/categories/new` | `CategoryFormScreen(initialType: ...)` | Tạo danh mục tùy chỉnh (`?type=expense\|income`) |
| `AppRoutes.categoryEdit` | `/categories/:id/edit` | `CategoryFormScreen(categoryId: id)` | Chỉnh sửa danh mục |

Helper:
- `AppRoutes.walletEditPath(String id) => '/wallets/$id/edit';`
- `AppRoutes.categoryNewPath(String type) => '/categories/new?type=$type';`
- `AppRoutes.categoryEditPath(String id) => '/categories/$id/edit';`

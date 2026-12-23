# Data Model: Quản lý Đa ví và Danh mục Thu/Chi

**Feature**: `010-wallets-categories` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

## 1. Không thay đổi schema SQLite / PostgreSQL

Cấu trúc bảng `wallets`, `categories` và `transactions` đã có sẵn trong `lib/core/database/tables/` và `supabase/migrations/20261220000001_initial_schema.sql` (`schemaVersion = 1`) **đáp ứng đầy đủ** mọi trường dữ liệu của `010-wallets-categories`.

**Cập nhật dữ liệu seed duy nhất** (idempotent, khớp quyết định `Q1`):
- Thêm danh mục mặc định thứ 11 vào `AppDatabase._seedDefaultCategories()` (và đảm bảo `supabase/seed.sql` đồng bộ):
  - `id`: `00000000-0000-4000-8000-000000000011`
  - `user_id`: `NULL`
  - `name`: `'Khác'`
  - `type`: `'income'`
  - `icon`: `'category'`
  - `color`: `'#475569'` (`cat12` trong `MASTER.md`)
  - `is_default`: `true`
  - `is_archived`: `false`
  - `sort_order`: `11`
- (Giữ nguyên 10 danh mục đã seed `00000000-0000-4000-8000-000000000001..10`, trong đó `00000000-0000-4000-8000-000000000010` là `'Khác'` loại `'expense'`.)

---

## 2. Domain Models

### 2.1. `WalletType` (`lib/features/wallets/domain/wallet_model.dart`)

| Enum Value | Giá trị DB | Nhãn hiển thị | Icon gợi ý mặc định |
| --- | --- | --- | --- |
| `WalletType.cash` | `'cash'` | `Tiền mặt` | `payments` |
| `WalletType.bank` | `'bank'` | `Ngân hàng` | `account_balance` |
| `WalletType.eWallet` | `'e_wallet'` | `Ví điện tử` | `account_balance_wallet` |

### 2.2. `WalletModel` (`Equatable`, map 1-1 với bảng Drift `Wallets`)

| Field | Kiểu Dart | Cột Drift (`wallets`) | Ràng buộc nghiệp vụ |
| --- | --- | --- | --- |
| `id` | `String` | `id` (UUID v4) | PK, sinh bởi `UuidGenerator.v4()` |
| `userId` | `String?` | `user_id` | Nullable (Guest mode) |
| `name` | `String` | `name` | Bắt buộc, `trim()`, độ dài `1–30` ký tự; duy nhất (case-insensitive) trong các ví chưa lưu trữ & chưa xóa mềm |
| `type` | `WalletType` | `type` | `'cash' \| 'bank' \| 'e_wallet'`; khóa không cho đổi nếu ví đã có giao dịch |
| `initialBalance` | `int` | `initial_balance` | Số nguyên VND, `>= 0` (để trống mặc định `0`), tối đa `999_999_999_999` |
| `colorHex` | `String` | `color` | HEX thuộc bảng 12 màu `MASTER.md` |
| `iconKey` | `String` | `icon` | Khóa thuộc `AppIconRegistry` |
| `isArchived` | `bool` | `is_archived` | Mặc định `false`; tối đa `20` ví có `isArchived == false` |
| `sortOrder` | `int` | `sort_order` | Thứ tự hiển thị tăng dần (cập nhật khi kéo thả) |
| `createdAt` | `DateTime` | `created_at` | UTC / local theo Drift |
| `updatedAt` | `DateTime` | `updated_at` | Tự cập nhật khi sửa/lưu trữ/xóa/sắp xếp |
| `deletedAt` | `DateTime?` | `deleted_at` | Soft delete |

### 2.3. `WalletWithBalance` (`Equatable`)

| Field | Kiểu Dart | Mô tả |
| --- | --- | --- |
| `wallet` | `WalletModel` | Thông tin ví gốc |
| `currentBalance` | `int` | Số dư hiện tại tính động (có thể âm; hiển thị dấu `-` và màu `danger` khi `< 0`) |
| `hasTransactions` | `bool` | Cho biết ví có bất kỳ giao dịch liên kết nào không (dùng khóa đổi loại ví và chặn xóa) |

### 2.4. `WalletTransactionEntry` (Projection tối thiểu cho hàm tính thuần)

| Field | Kiểu Dart | Nguồn |
| --- | --- | --- |
| `type` | `String` | `transactions.type` (`income` / `expense` / `transfer`) |
| `amount` | `int` | `transactions.amount` (`> 0`) |
| `walletId` | `String` | `transactions.wallet_id` |
| `toWalletId` | `String?` | `transactions.to_wallet_id` |
| `isDeleted` | `bool` | `transactions.deleted_at != null` |

---

### 2.5. `CategoryType` (`lib/features/categories/domain/category_model.dart`)

| Enum Value | Giá trị DB | Nhãn tab |
| --- | --- | --- |
| `CategoryType.expense` | `'expense'` | `Chi` |
| `CategoryType.income` | `'income'` | `Thu` |

### 2.6. `CategoryModel` (`Equatable`, map 1-1 với bảng Drift `Categories`)

| Field | Kiểu Dart | Cột Drift (`categories`) | Ràng buộc nghiệp vụ |
| --- | --- | --- | --- |
| `id` | `String` | `id` (UUID v4) | PK |
| `userId` | `String?` | `user_id` | `null` cho danh mục mặc định hoặc Guest |
| `name` | `String` | `name` | Bắt buộc, `trim()`, độ dài `1–24` ký tự; duy nhất (case-insensitive) trong cùng `type` ở các mục đang hoạt động |
| `type` | `CategoryType` | `type` | `'income' \| 'expense'`; không được đổi đối với danh mục mặc định |
| `iconKey` | `String` | `icon` | Khóa thuộc `AppIconRegistry` |
| `colorHex` | `String` | `color` | HEX thuộc bảng 12 màu `MASTER.md` |
| `isDefault` | `bool` | `is_default` | `true` = danh mục hệ thống (cấm xóa, cấm đổi `type`) |
| `isArchived` | `bool` | `is_archived` | `true` = đang ẩn/lưu trữ (danh mục `"Khác"` mặc định cấm đặt `true`) |
| `sortOrder` | `int` | `sort_order` | Thứ tự hiển thị tăng dần |
| `createdAt` | `DateTime` | `created_at` | — |
| `updatedAt` | `DateTime` | `updated_at` | — |
| `deletedAt` | `DateTime?` | `deleted_at` | Soft delete |

**Getter bảo vệ**:
- `bool get isProtectedOther => isDefault && (id == kDefaultOtherExpenseCategoryId || id == kDefaultOtherIncomeCategoryId);`
- `bool get canArchive => !isProtectedOther;`
- `bool get canDelete => !isDefault;` (cộng thêm điều kiện `!hasTransactions` khi xóa ở tầng repository).
- `bool get canChangeType => !isDefault;` (với danh mục tùy chỉnh, tầng repository kiểm tra thêm `!hasTransactions` trước khi cho phép đổi `type`).

---

## 3. Hằng số Validation (`WalletConstraints` & `CategoryConstraints`)

| Hằng số | Giá trị | Căn cứ spec |
| --- | --- | --- |
| `maxActiveWallets` | `20` | `FR-002` (chặn tạo mới & khôi phục khi đủ 20) |
| `minWalletNameLength` / `maxWalletNameLength` | `1` / `30` | `FR-002` |
| `minInitialBalance` / `maxInitialBalance` | `0` / `999_999_999_999` | `FR-004`, Assumptions |
| `minCategoryNameLength` / `maxCategoryNameLength` | `1` / `24` | `FR-012` |

Hàm chuẩn hóa kiểm tra trùng tên: `normalizeEntityName(String raw) => raw.trim().toLowerCase()`.

---

## 4. State Transitions

### Vòng đời Ví (`Wallet`)

```text
[Chưa tạo] --create (active < 20, tên duy nhất, initialBalance >= 0)--> [Active]
[Active]   --archive-------------------------------------------------> [Archived] (loại khỏi Tổng tài sản)
[Archived] --restore (active < 20, không trùng tên Active)-----------> [Active]   (cộng lại Tổng tài sản)
[Active/Archived] --softDelete (chỉ khi hasTransactions == false)----> [SoftDeleted] (deleted_at != null)
```

### Vòng đời Danh mục (`Category`)

```text
[Mặc định "Khác" (Chi/Thu)] --> Chỉ xem; CẤM ẩn, xóa, đổi loại
[Mặc định khác]             --archive--> [Archived] --restore--> [Active]  (CẤM xóa, đổi loại)
[Tùy chỉnh mới]             --create (tên duy nhất trong type active)--> [Active]
[Tùy chỉnh Active]          --archive--> [Archived] --restore (không trùng tên Active cùng type)--> [Active]
[Tùy chỉnh Active/Archived] --softDelete (chỉ khi hasTransactions == false)--> [SoftDeleted]
```

---

## 5. Pure Balance Formula

```text
currentBalance(W) = W.initialBalance
  + sum(tx.amount where !tx.isDeleted && tx.type == 'income'   && tx.walletId == W.id)
  - sum(tx.amount where !tx.isDeleted && tx.type == 'expense'  && tx.walletId == W.id)
  - sum(tx.amount where !tx.isDeleted && tx.type == 'transfer' && tx.walletId == W.id)
  + sum(tx.amount where !tx.isDeleted && tx.type == 'transfer' && tx.toWalletId == W.id)

totalAssets = sum(item.currentBalance for item in wallets where !item.wallet.isArchived && item.wallet.deletedAt == null)
```

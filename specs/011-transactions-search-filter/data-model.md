# Data Model: Quản lý Giao dịch Thu/Chi/Chuyển khoản & Tìm kiếm, Lọc

**Feature**: `011-transactions-search-filter` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

## 1. Không thay đổi schema SQLite / PostgreSQL

Bảng `transactions` và `app_settings` đã có sẵn trong `lib/core/database/tables/` và `supabase/migrations/20261220000001_initial_schema.sql` (`schemaVersion = 1`) **đáp ứng đầy đủ** mọi trường dữ liệu của `011-transactions-search-filter`:
- `CHECK (type IN ('income', 'expense', 'transfer'))`
- `CHECK (amount > 0)`
- `CHECK (source IN ('manual', 'ocr', 'nlp', 'recurring', 'voice'))`
- `CHECK ((type = 'transfer' AND to_wallet_id IS NOT NULL AND to_wallet_id <> wallet_id AND category_id IS NULL) OR (type IN ('income', 'expense') AND category_id IS NOT NULL AND to_wallet_id IS NULL))`

Không cần đổi `schemaVersion`, không cần sửa migration Supabase.

---

## 2. Domain Models (`lib/features/transactions/domain/`)

### 2.1. `TransactionType` & `TransactionSource`

| Enum | Giá trị DB | Nhãn hiển thị |
| --- | --- | --- |
| `TransactionType.expense` | `'expense'` | `Chi` |
| `TransactionType.income` | `'income'` | `Thu` |
| `TransactionType.transfer` | `'transfer'` | `Chuyển khoản` |
| `TransactionSource.manual` | `'manual'` | `Nhập tay` |
| `TransactionSource.ocr` | `'ocr'` | `Quét hóa đơn` |
| `TransactionSource.nlp` | `'nlp'` | `Nhập thông minh` |
| `TransactionSource.recurring` | `'recurring'` | `Định kỳ` |
| `TransactionSource.voice` | `'voice'` | `Giọng nói` |

### 2.2. `TransactionModel` (`Equatable`, map 1-1 với bảng Drift `Transactions`)

| Field | Kiểu Dart | Cột Drift (`transactions`) | Ràng buộc nghiệp vụ |
| --- | --- | --- | --- |
| `id` | `String` | `id` (UUID v4) | PK, sinh bởi `UuidGenerator.v4()` |
| `userId` | `String?` | `user_id` | Nullable (Guest mode) |
| `type` | `TransactionType` | `type` | `'income' \| 'expense' \| 'transfer'`; **khóa cố định khi sửa** |
| `amount` | `int` | `amount` | VND số nguyên, `1 <= amount <= 999_999_999_999` |
| `walletId` | `String` | `wallet_id` | FK -> `wallets.id` (ví nguồn với `transfer`) |
| `toWalletId` | `String?` | `to_wallet_id` | Bắt buộc và `!= walletId` với `transfer`; `null` với `income`/`expense` |
| `categoryId` | `String?` | `category_id` | Bắt buộc đúng `type` với `income`/`expense`; `null` với `transfer` |
| `note` | `String?` | `note` | Tối đa `200` ký tự sau khi `trim()` (rỗng lưu `null`) |
| `occurredAt` | `DateTime` | `occurred_at` | Lưu **UTC**; hiển thị/nhóm theo **local timezone**; không quá hôm nay |
| `attachmentPath` | `String?` | `attachment_path` | Mobile: đường dẫn file cục bộ; Web: `data:image/jpeg;base64,...` (`<= 1.5 MB`) |
| `source` | `TransactionSource` | `source` | Mặc định `TransactionSource.manual` |
| `recurringRuleId` | `String?` | `recurring_rule_id` | Nullable (dùng cho `012`) |
| `createdAt` | `DateTime` | `created_at` | UTC |
| `updatedAt` | `DateTime` | `updated_at` | UTC |
| `deletedAt` | `DateTime?` | `deleted_at` | Soft delete |

### 2.3. `TransactionFilter` (`Equatable`, immutable — không lưu giữa các lần mở app)

```dart
enum DateRangePreset { all, today, last7Days, thisMonth, lastMonth, custom }
```

| Field | Kiểu Dart | Mặc định | Ý nghĩa |
| --- | --- | --- | --- |
| `keyword` | `String` | `''` | Tìm trong `note` và tên danh mục (không dấu, không hoa/thường, debounce `300ms`) |
| `datePreset` | `DateRangePreset` | `all` | Lối tắt khoảng ngày |
| `startDate` | `DateTime?` | `null` | Đầu khoảng ngày theo múi giờ local (`00:00:00.000`) |
| `endDate` | `DateTime?` | `null` | Cuối khoảng ngày theo múi giờ local (`23:59:59.999`) |
| `types` | `Set<TransactionType>` | `{}` (tất cả) | Tập loại giao dịch đang lọc |
| `walletIds` | `Set<String>` | `{}` (tất cả) | Với `transfer`, khớp nếu `walletId` **hoặc** `toWalletId` thuộc tập này |
| `categoryIds` | `Set<String>` | `{}` (tất cả) | Khi không rỗng, mặc định **loại trừ `transfer`** |
| `minAmount` | `int?` | `null` | Số tiền tối thiểu (`>= 0`) |
| `maxAmount` | `int?` | `null` | Số tiền tối đa (`>= minAmount`) |

Helper getters: `bool get isEmpty`, `bool get hasActiveFilters`, `int get activeFilterCount`.

### 2.4. Aggregation Models (dùng chung cho `011`, `020`, `021`, `022`)

- **`TransactionSummary`**: `int totalIncome`, `int totalExpense`, `int count` (getter `int get netCashFlow => totalIncome - totalExpense`). **Lưu ý**: `transfer` KHÔNG cộng vào `totalIncome` hay `totalExpense`.
- **`TransactionDayGroup`**: `DateTime day` (local date `yyyy-MM-dd`), `int totalIncome`, `int totalExpense`, `List<TransactionModel> transactions`.
- **`TransactionPageState`**: `List<TransactionModel> items`, `TransactionSummary summary`, `int totalCount`, `bool hasMore`, `bool isLoadingMore`.
- **`CategoryExpenseTotal`**: `String categoryId`, `int totalAmount`, `int transactionCount` (dùng cho biểu đồ Pie / ngân sách `020`, `021`).
- **`CashFlowBucket`**: `DateTime periodStart`, `String label`, `int totalIncome`, `int totalExpense` (dùng cho biểu đồ Bar/Line theo ngày/tuần/tháng ở `020`).
- **`TimeGranularity`**: `enum TimeGranularity { day, week, month }`.

---

## 3. Hằng số Validation (`TransactionConstraints`)

| Hằng số | Giá trị | Căn cứ |
| --- | --- | --- |
| `minAmount` / `maxAmount` | `1` / `999_999_999_999` | `FR-001`, `FR-002` |
| `maxNoteLength` | `200` | `Clarifications Q2` |
| `defaultPageSize` | `30` | `Clarifications Q3` |
| `searchDebounce` | `Duration(milliseconds: 300)` | `Clarifications Q3` |
| `quickAmountIncrements` | `[10000, 50000, 100000, 500000]` | `FR-003` |
| `maxAttachmentWidth` / `imageQuality` | `1280` / `80` | `Clarifications Q5` |
| `maxWebAttachmentBytes` | `1_500_000` (`1.5 MB`) | An toàn bộ nhớ IndexedDB/WASM trên Web |

---

## 4. State Transitions

```text
[Tạo mới Chi/Thu] --(amount 1..999_999_999_999, wallet active, category active đúng type, occurredAt <= cuối hôm nay)--> [Active]
[Tạo mới Chuyển khoản] --(amount hợp lệ, walletId != toWalletId, cả 2 active, categoryId = null)--> [Active]
[Active] --(sửa: khóa type; cho đổi số tiền, ví, danh mục cùng type, ngày, ghi chú, ảnh)--> [Active]
[Active] --(xóa mềm + xác nhận)--> [SoftDeleted] (deleted_at != null; số dư ví tự hoàn lại)
```

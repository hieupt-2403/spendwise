# Thiết kế Cơ sở Dữ liệu SpendWise

> Tài liệu mô tả kiến trúc dữ liệu **offline-first** cho ứng dụng **SpendWise** (Flutter Android + Web), sử dụng **Drift (SQLite)** làm nguồn dữ liệu chính tại thiết bị và **Supabase (PostgreSQL)** để lưu trữ/đồng bộ đám mây.

---

## 1. Nguyên tắc Chung

- **Khóa chính UUID v4**: Toàn bộ bảng đồng bộ dùng `id` kiểu UUID v4 sinh ở client (`UuidGenerator.v4()`) để tạo bản ghi offline không trùng khóa.
- **Chuẩn hóa đa người dùng & đồng bộ**:
  - Mọi bảng dữ liệu người dùng có `user_id` (nullable tại local khi ở chế độ Guest; `NOT NULL` trên Supabase trừ danh mục mặc định hệ thống), `created_at`, `updated_at`, `deleted_at` (soft delete).
  - Bảng local Drift có thêm `sync_status` (`pending` / `synced` / `conflict`) và `last_synced_at`.
- **Tiền tệ kiểu số nguyên**: Toàn bộ giá trị tiền tệ (VND) lưu bằng kiểu số nguyên (`INTEGER` trong SQLite, `BIGINT` trong PostgreSQL), **KHÔNG dùng `double`**. Cột `amount` luôn `> 0`; chiều dòng tiền xác định bởi cột `type`.
- **Quy ước đặt tên**: Toàn bộ tên bảng và tên cột dùng `snake_case`, tiếng Anh.
- **Bảo mật**: Không lưu URL/API key Supabase trong mã nguồn; bảng `app_settings` chỉ lưu cục bộ và tuyệt đối không lưu PIN dạng rõ (chỉ lưu hash).

---

## 2. Sơ đồ Quan hệ (ERD)

```mermaid
erDiagram
  profiles {
    uuid id PK
    text display_name
    text currency
    text locale
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  wallets {
    uuid id PK
    uuid user_id
    text name
    text type
    bigint initial_balance
    text color
    text icon
    boolean is_archived
    int sort_order
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  categories {
    uuid id PK
    uuid user_id
    text name
    text type
    text icon
    text color
    boolean is_default
    boolean is_archived
    int sort_order
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  recurring_rules {
    uuid id PK
    uuid user_id
    text type
    bigint amount
    uuid wallet_id FK
    uuid category_id FK
    text note
    text frequency
    int interval
    timestamptz start_date
    timestamptz end_date
    timestamptz next_run_at
    boolean is_active
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  transactions {
    uuid id PK
    uuid user_id
    text type
    bigint amount
    uuid wallet_id FK
    uuid to_wallet_id FK
    uuid category_id FK
    text note
    timestamptz occurred_at
    text attachment_path
    text source
    uuid recurring_rule_id FK
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  budgets {
    uuid id PK
    uuid user_id
    uuid category_id FK
    bigint amount_limit
    text period
    date start_month
    jsonb alert_thresholds
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  saving_goals {
    uuid id PK
    uuid user_id
    text name
    bigint target_amount
    bigint current_amount
    timestamptz target_date
    text icon
    text color
    boolean is_completed
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  saving_goal_contributions {
    uuid id PK
    uuid user_id
    uuid goal_id FK
    uuid wallet_id FK
    bigint amount
    timestamptz contributed_at
    text note
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  split_bills {
    uuid id PK
    uuid user_id
    text title
    bigint total_amount
    timestamptz occurred_at
    text note
    uuid transaction_id FK
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  split_bill_participants {
    uuid id PK
    uuid user_id
    uuid split_bill_id FK
    text name
    bigint share_amount
    boolean is_paid
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  ai_chat_messages {
    uuid id PK
    uuid user_id
    text role
    text content
    timestamptz created_at
    timestamptz updated_at
    timestamptz deleted_at
  }

  app_settings {
    text key PK
    text value
    timestamptz updated_at
  }

  wallets ||--o{ transactions : "wallet_id / to_wallet_id"
  categories ||--o{ transactions : "category_id"
  recurring_rules ||--o{ transactions : "recurring_rule_id"
  wallets ||--o{ recurring_rules : "wallet_id"
  categories ||--o{ recurring_rules : "category_id"
  categories ||--o{ budgets : "category_id"
  saving_goals ||--o{ saving_goal_contributions : "goal_id"
  wallets ||--o{ saving_goal_contributions : "wallet_id"
  transactions ||--o{ split_bills : "transaction_id"
  split_bills ||--o{ split_bill_participants : "split_bill_id"
```

---

## 3. Chi tiết Các Bảng

> **Các cột đồng bộ chuẩn** trên các bảng dữ liệu người dùng: `user_id` (UUID, nullable ở local Guest), `created_at` (DateTime/TIMESTAMPTZ), `updated_at` (DateTime/TIMESTAMPTZ), `deleted_at` (nullable), và riêng Drift local có `sync_status` (`pending` / `synced` / `conflict`), `last_synced_at` (nullable).

### 3.1. `profiles`

| Cột | Kiểu (Drift / Postgres) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `id` | `TEXT` / `UUID` | PK, trùng `auth.users.id` của Supabase |
| `display_name` | `TEXT` | Nullable, tên hiển thị người dùng |
| `currency` | `TEXT` | `NOT NULL DEFAULT 'VND'` |
| `locale` | `TEXT` | `NOT NULL DEFAULT 'vi_VN'` |
| Cột đồng bộ | — | `created_at`, `updated_at`, `deleted_at`, local thêm `sync_status`, `last_synced_at` |

### 3.2. `wallets`

| Cột | Kiểu (Drift / Postgres) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `id` | `TEXT` / `UUID` | PK (UUID v4) |
| `name` | `TEXT` | `NOT NULL`, tên ví (Ví tiền mặt, Techcombank, MoMo...) |
| `type` | `TEXT` | `CHECK (type IN ('cash', 'bank', 'e_wallet'))` |
| `initial_balance` | `INTEGER` / `BIGINT` | `NOT NULL DEFAULT 0`, số dư ban đầu (VND) |
| `color` | `TEXT` | `NOT NULL`, mã màu HEX |
| `icon` | `TEXT` | `NOT NULL`, tên icon Material Symbols |
| `is_archived` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` |
| Cột đồng bộ | — | `user_id`, `created_at`, `updated_at`, `deleted_at`, local sync columns |

### 3.3. `categories`

| Cột | Kiểu (Drift / Postgres) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `id` | `TEXT` / `UUID` | PK (11 danh mục mặc định dùng UUID cố định `00000000-0000-4000-8000-000000000001..11`, gồm `"Khác"` cho cả `expense` (`...0010`) và `income` (`...0011`), không đổi `schemaVersion`) |
| `user_id` | `TEXT` / `UUID` | `NULL` = danh mục mặc định hệ thống (chỉ đọc trên Supabase) |
| `name` | `TEXT` | `NOT NULL` |
| `type` | `TEXT` | `CHECK (type IN ('income', 'expense'))` |
| `icon` | `TEXT` | `NOT NULL`, khớp bảng icon trong `MASTER.md` mục 7.2 |
| `color` | `TEXT` | `NOT NULL`, mã HEX khớp bảng 12 màu trong `MASTER.md` |
| `is_default` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` |
| `is_archived` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` |
| Cột đồng bộ | — | `created_at`, `updated_at`, `deleted_at`, local sync columns |

### 3.4. `transactions`

| Cột | Kiểu (Drift / Postgres) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `id` | `TEXT` / `UUID` | PK (UUID v4) |
| `type` | `TEXT` | `CHECK (type IN ('income', 'expense', 'transfer'))` |
| `amount` | `INTEGER` / `BIGINT` | `NOT NULL CHECK (amount > 0)` |
| `wallet_id` | `TEXT` / `UUID` | `NOT NULL`, FK -> `wallets.id` |
| `to_wallet_id` | `TEXT` / `UUID` | Nullable, FK -> `wallets.id` (chỉ dùng cho `transfer`) |
| `category_id` | `TEXT` / `UUID` | Nullable, FK -> `categories.id` (`NULL` với `transfer`) |
| `note` | `TEXT` | Nullable |
| `occurred_at` | `DateTime` / `TIMESTAMPTZ` | `NOT NULL`, thời điểm phát sinh giao dịch |
| `attachment_path` | `TEXT` | Nullable, đường dẫn ảnh hóa đơn (local/storage) |
| `source` | `TEXT` | `CHECK (source IN ('manual', 'ocr', 'nlp', 'recurring', 'voice'))` |
| `recurring_rule_id` | `TEXT` / `UUID` | Nullable, FK -> `recurring_rules.id` |
| Cột đồng bộ | — | `user_id`, `created_at`, `updated_at`, `deleted_at`, local sync columns |

- **CHECK Constraint bắt buộc**:
  - Nếu `type = 'transfer'`: `to_wallet_id IS NOT NULL AND to_wallet_id <> wallet_id AND category_id IS NULL`.
  - Nếu `type IN ('income', 'expense')`: `category_id IS NOT NULL AND to_wallet_id IS NULL`.

### 3.5. `recurring_rules`

| Cột | Kiểu (Drift / Postgres) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `id` | `TEXT` / `UUID` | PK |
| `type` | `TEXT` | `CHECK (type IN ('income', 'expense'))` |
| `amount` | `INTEGER` / `BIGINT` | `NOT NULL CHECK (amount > 0)` |
| `wallet_id` | `TEXT` / `UUID` | `NOT NULL`, FK -> `wallets.id` |
| `category_id` | `TEXT` / `UUID` | `NOT NULL`, FK -> `categories.id` |
| `note` | `TEXT` | Nullable |
| `frequency` | `TEXT` | `CHECK (frequency IN ('daily', 'weekly', 'monthly'))` |
| `interval` | `INTEGER` | `NOT NULL DEFAULT 1 CHECK ("interval" > 0)` |
| `start_date` | `DateTime` / `TIMESTAMPTZ` | `NOT NULL` |
| `end_date` | `DateTime` / `TIMESTAMPTZ` | Nullable |
| `next_run_at` | `DateTime` / `TIMESTAMPTZ` | `NOT NULL` |
| `is_active` | `BOOLEAN` | `NOT NULL DEFAULT TRUE` |
| Cột đồng bộ | — | `user_id`, `created_at`, `updated_at`, `deleted_at`, local sync columns |

### 3.6. `budgets`

| Cột | Kiểu (Drift / Postgres) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `id` | `TEXT` / `UUID` | PK |
| `category_id` | `TEXT` / `UUID` | `NOT NULL`, FK -> `categories.id` |
| `amount_limit` | `INTEGER` / `BIGINT` | `NOT NULL CHECK (amount_limit > 0)` |
| `period` | `TEXT` | `NOT NULL DEFAULT 'monthly' CHECK (period IN ('monthly'))` |
| `start_month` | `DateTime` / `DATE` | `NOT NULL`, ngày đầu tháng áp dụng (ví dụ `2026-12-01`) |
| `alert_thresholds` | `TEXT (JSON)` / `JSONB` | Mặc định `[80, 100]` |
| Cột đồng bộ | — | `user_id`, `created_at`, `updated_at`, `deleted_at`, local sync columns |

### 3.7. `saving_goals` & `saving_goal_contributions`

| Bảng | Cột chính | Kiểu | Ràng buộc & Ghi chú |
| --- | --- | --- | --- |
| `saving_goals` | `name`, `target_amount`, `current_amount`, `target_date`, `icon`, `color`, `is_completed` | `TEXT`, `BIGINT`, `TIMESTAMPTZ`, `BOOLEAN` | `target_amount > 0`, `current_amount >= 0` |
| `saving_goal_contributions` | `goal_id`, `wallet_id` (nullable), `amount`, `contributed_at`, `note` | `UUID`, `BIGINT`, `TIMESTAMPTZ`, `TEXT` | `amount > 0`, FK -> `saving_goals.id`, `wallets.id` |

### 3.8. `split_bills` & `split_bill_participants`

| Bảng | Cột chính | Kiểu | Ràng buộc & Ghi chú |
| --- | --- | --- | --- |
| `split_bills` | `title`, `total_amount`, `occurred_at`, `note`, `transaction_id` (nullable) | `TEXT`, `BIGINT`, `TIMESTAMPTZ`, `UUID` | `total_amount > 0`, liên kết tùy chọn tới `transactions.id` |
| `split_bill_participants` | `split_bill_id`, `name`, `share_amount`, `is_paid` | `UUID`, `TEXT`, `BIGINT`, `BOOLEAN` | `share_amount > 0`, FK -> `split_bills.id` |

### 3.9. `ai_chat_messages`

| Cột | Kiểu (Drift / Postgres) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `id` | `TEXT` / `UUID` | PK |
| `role` | `TEXT` | `CHECK (role IN ('user', 'assistant'))` |
| `content` | `TEXT` | `NOT NULL` |
| Cột đồng bộ | — | `user_id`, `created_at`, `updated_at`, `deleted_at`, local sync columns |

### 3.10. `app_settings` (Chỉ lưu Local)

| Cột | Kiểu (Drift) | Ràng buộc & Ghi chú |
| --- | --- | --- |
| `key` | `TEXT` | PK (ví dụ: `theme_mode`, `pin_hash`, `biometric_enabled`) |
| `value` | `TEXT` | `NOT NULL` (PIN BẮT BUỘC lưu dạng hash kèm salt, cấm lưu plain text) |
| `updated_at` | `DateTime` | `NOT NULL` |

---

## 4. Quy tắc Tính Số dư Ví & Giao dịch Chuyển khoản

### 4.1. Lựa chọn phương án tính số dư ví

SpendWise chọn phương án **tính động (computed balance) từ `initial_balance` và các giao dịch đang hoạt động (`deleted_at IS NULL`)**, KHÔNG lưu cột cache `balance` trên bảng `wallets`.

**Lý do**:
1. **Nhất quán tuyệt đối offline-first**: Khi thêm/sửa/xóa mềm giao dịch hoặc đồng bộ xung đột từ Supabase, không bao giờ xảy ra lệch giữa số dư hiển thị và sổ cái `transactions`.
2. **Đơn giản hóa sync**: Không cần giải quyết conflict trên hai trường độc lập (`wallets.balance` và `transactions`).
3. **Hiệu năng đủ nhanh với SQLite index**: Các index trên `transactions(wallet_id)` và `transactions(occurred_at)` giúp truy vấn tổng hợp cho vài nghìn giao dịch mất dưới vài mili-giây; `WalletsDao.watchBalance(walletId)` tự động phát sự kiện reactive mỗi khi `wallets` hoặc `transactions` thay đổi.

### 4.2. Công thức tính số dư ví `W`

```text
Số dư(W) = W.initial_balance
         + SUM(amount | type = 'income'   AND wallet_id = W.id    AND deleted_at IS NULL)
         - SUM(amount | type = 'expense'  AND wallet_id = W.id    AND deleted_at IS NULL)
         - SUM(amount | type = 'transfer' AND wallet_id = W.id    AND deleted_at IS NULL)
         + SUM(amount | type = 'transfer' AND to_wallet_id = W.id AND deleted_at IS NULL)
```

### 4.3. Quy tắc xử lý giao dịch Chuyển khoản (`transfer`)

- Bắt buộc có `wallet_id` (ví nguồn) và `to_wallet_id` (ví đích) khác nhau (`to_wallet_id <> wallet_id`).
- `category_id` BẮT BUỘC là `NULL`.
- Giao dịch `transfer` làm giảm số dư ví nguồn và tăng số dư ví đích cùng một lượng `amount`, do đó **tổng tài sản ròng không đổi** và **không được tính** vào tổng thu nhập hay tổng chi tiêu trong báo cáo thống kê / ngân sách.

---

## 5. Quy tắc Đồng bộ & Luồng Guest -> Đăng nhập

### 5.1. Cơ chế đồng bộ

- **Mốc thời gian chuẩn**: Mọi timestamp lưu theo UTC; trên Supabase, trigger `set_updated_at()` tự động cập nhật `updated_at = NOW()` mỗi khi bản ghi thay đổi.
- **Giải quyết xung đột (Last-Write-Wins)**: Khi đồng bộ 2 chiều, so sánh `updated_at` của bản ghi local và cloud; bản ghi có `updated_at` mới hơn sẽ thắng. Nếu có tranh chấp đặc biệt cần xử lý thủ công, local đánh dấu `sync_status = 'conflict'`.
- **Soft Delete**: Khi người dùng xóa bản ghi, hệ thống gán `deleted_at = NOW()`, `updated_at = NOW()` và `sync_status = 'pending'`. Khi đẩy lên Supabase, bản ghi mang `deleted_at` để các thiết bị khác kéo về và ẩn đồng bộ, không xóa cứng ngay.
- **Chu trình Push / Pull**:
  1. **Push**: Lấy các dòng local có `sync_status = 'pending'` và `user_id IS NOT NULL`, upsert lên Supabase theo thứ tự phụ thuộc khóa ngoại (`profiles` -> `wallets` -> `categories` -> `recurring_rules` -> `transactions` -> `budgets` -> `saving_goals` -> `saving_goal_contributions` -> `split_bills` -> `split_bill_participants` -> `ai_chat_messages`), sau đó cập nhật `sync_status = 'synced'` và `last_synced_at = NOW()`.
  2. **Pull**: Kéo các dòng trên Supabase có `updated_at > last_synced_at` về ghi/cập nhật vào Drift (đặt `sync_status = 'synced'`).

### 5.2. Luồng Chế độ Guest -> Đăng ký / Đăng nhập

1. Ở chế độ **Guest**, người dùng thao tác bình thường trên Drift local với `user_id = NULL` và `sync_status = 'pending'`. Các danh mục mặc định hệ thống có `is_default = TRUE` và `user_id = NULL` với UUID cố định trùng khớp `supabase/seed.sql`.
2. Khi người dùng **đăng ký hoặc đăng nhập** Supabase thành công và nhận `uid = auth.uid()`:
   - Chạy một transaction cục bộ trong Drift để gán `user_id = uid` và `sync_status = 'pending'`, `updated_at = NOW()` cho tất cả bản ghi người dùng hiện có `user_id IS NULL` (trừ bảng `categories` có `is_default = TRUE`, vẫn giữ `user_id = NULL`).
   - Tạo hoặc đồng bộ bản ghi `profiles` với `id = uid`.
   - Kích hoạt chu trình **Push** toàn bộ dữ liệu vừa gắn `user_id` lên Supabase, sau đó **Pull** dữ liệu cũ (nếu tài khoản đã từng dùng ở thiết bị khác) về hợp nhất.

---

## 6. Phân công Sở hữu Bảng (3 Thành viên)

| Thành viên | Dải `specs/` | Bảng & Thành phần sở hữu |
| --- | --- | --- |
| **Dương** | `001 – 009` | `profiles`, `ai_chat_messages`, hạ tầng `sync` (Push/Pull, conflict handling, Guest -> Auth migration) |
| **Hiếu** | `010 – 019` | `wallets`, `categories`, `transactions`, `recurring_rules`, `app_settings` |
| **Kiên** | `020 – 029` | `budgets`, `saving_goals`, `saving_goal_contributions`, `split_bills`, `split_bill_participants` |

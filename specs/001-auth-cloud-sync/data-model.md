# Data Model: `001-auth-cloud-sync`

**Feature**: Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây  
**Branch**: `feat/duong-auth-sync` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

---

## 1. Domain Models & Enums

### 1.1. Xác thực & Phiên làm việc (`lib/features/auth/domain/`)

| Model / Enum | Thành phần & Trường | Ý nghĩa & Ràng buộc |
| --- | --- | --- |
| `AuthStatus` | `initializing`, `unauthenticated`, `guest`, `authenticated` | Trạng thái phiên toàn ứng dụng quyết định luồng điều hướng `GoRouter`. |
| `AuthProviderType` | `email`, `google` | Phương thức đăng nhập của tài khoản đã xác thực. |
| `AuthSession` | `status` (`AuthStatus`), `userId` (`String?`), `email` (`String?`), `displayName` (`String?`), `provider` (`AuthProviderType?`), `isEmailVerified` (`bool`), `isFromCache` (`bool`), `isPasswordRecovery` (`bool`, mặc định `false`) | Immutable snapshot phiên hiện hành. Khi `status == authenticated`: `userId != null && userId.isNotEmpty`. Khi `status == guest`: `userId == null`. `isPasswordRecovery` bật `true` khi nhận sự kiện `passwordRecovery` từ Supabase để `GoRouter` ép/giữ tuyến `/auth/reset-password`, đặt lại `false` sau khi `updatePassword()` thành công hoặc `signOut()`. |
| `AuthSignUpOutcome` | `session` (`AuthSession?`), `requiresEmailVerification` (`bool`), `email` (`String`) | Kết quả trả về từ `signUpWithEmail` phân biệt nhánh cần xác minh email (`session == null`) vs vào thẳng màn hình chính. |
| `UserProfileModel` | `id` (`String`), `displayName` (`String?`), `currency` (`String`, mặc định `'VND'`), `locale` (`String`, mặc định `'vi_VN'`), `createdAt` (`DateTime`), `updatedAt` (`DateTime`), `deletedAt` (`DateTime?`) | Ánh xạ 1-1 với bảng `profiles` (`id == auth.uid()`). |
| `SignOutChoice` | `syncAndSignOut`, `cancel`, `discardAndSignOut` | Lựa chọn của người dùng khi nhấn Đăng xuất trong lúc còn thay đổi chưa đồng bộ (`pendingCount > 0`). |

### 1.2. Đồng bộ & Trạng thái Mạng (`lib/features/sync/domain/`)

| Model / Enum | Thành phần & Trường | Ý nghĩa & Ràng buộc |
| --- | --- | --- |
| `SyncPhase` | `idle`, `syncing`, `synced`, `offline`, `error`, `unconfigured` | Trạng thái đồng bộ hiển thị trong màn hình Cài đặt (FR-020, FR-023). |
| `SyncStateSnapshot` | `phase` (`SyncPhase`), `pendingCount` (`int`), `conflictCount` (`int`), `lastSyncedAt` (`DateTime?`), `errorMessage` (`String?`), `isRealtimeConnected` (`bool`) | State tổng hợp do `SyncController` phát hành. `pendingCount >= 0`, `conflictCount >= 0`. |
| `SyncBatchOutcome` | `pushedCount` (`int`), `pulledCount` (`int`), `conflictCount` (`int`), `completedAt` (`DateTime`) | Kết quả của một chu trình đồng bộ 2 chiều. |
| `SyncConflictResolution` | `remoteWins`, `localWins`, `markedConflict` | Kết quả giải quyết LWW giữa bản ghi local `pending` và bản ghi remote mới kéo về. |
| `SyncPullStats` | `pulledCount` (`int`), `appliedCount` (`int`), `conflictCount` (`int`), `maxServerUpdatedAt` (`DateTime?`) | Thống kê kết quả `SyncDao.applyPulledRows` cho từng bảng, kèm mốc `updated_at` lớn nhất từ server để cập nhật watermark không phụ thuộc đồng hồ máy khách. |

---

## 2. Quy tắc Xác thực Dữ liệu Đầu vào (Validation Rules)

| Trường | Quy tắc | Thông báo lỗi tiếng Việt mẫu |
| --- | --- | --- |
| `email` | Trim khoảng trắng; không rỗng; khớp regex email hợp lệ (`^[^@\s]+@[^@\s]+\.[^@\s]+$`). | `"Vui lòng nhập địa chỉ email hợp lệ."` |
| `password` | Không rỗng; độ dài `>= 8` ký tự (tối đa `72` ký tự theo giới hạn bcrypt/Supabase). | `"Mật khẩu phải có ít nhất 8 ký tự."` |
| `confirmPassword` | Phải khớp chính xác với `password` trong màn hình Đăng ký và Đặt lại mật khẩu. | `"Mật khẩu xác nhận không khớp."` |
| `displayName` | Optional khi đăng ký; nếu nhập hoặc chỉnh sửa trong Cài đặt thì trim, `1..50` ký tự (khi để trống lúc đăng ký sẽ fallback theo thứ tự: tên từ Google OAuth → phần trước `@` của email → `"Người dùng SpendWise"`). | `"Tên hiển thị tối đa 50 ký tự."` |

---

## 3. Thứ tự Phụ thuộc 11 Bảng Đồng bộ (Drift ↔ Supabase)

> Toàn bộ 11 bảng đồng bộ dùng khóa chính UUID v4, chuẩn hóa thời gian UTC, và hỗ trợ xóa mềm (`deleted_at`). Bảng `app_settings` chỉ lưu cục bộ.

### 3.1. Thứ tự Push / Pull (Cha → Con)

| Thứ tự | Bảng | Khóa định danh sở hữu | Điều kiện lọc Sync | Ghi chú ánh xạ cột đặc biệt |
| :---: | --- | --- | --- | --- |
| 1 | `profiles` | `id == uid` | Bảng hồ sơ không có `user_id`; khóa chính `id` trùng `auth.uid()`. | `currency` mặc định `'VND'`, `locale` mặc định `'vi_VN'`. |
| 2 | `wallets` | `user_id == uid` | Tất cả dòng cá nhân (bao gồm soft-deleted). | `initial_balance` kiểu `int`/`BIGINT`. |
| 3 | `categories` | `user_id == uid` | **Chỉ** đồng bộ dòng có `is_default = false`. Không đẩy, không ghi đè 11 danh mục mặc định (`user_id IS NULL`). | Vi phạm constraint `chk_categories_default_owner` nếu gửi `is_default = true` kèm `user_id`. |
| 4 | `recurring_rules` | `user_id == uid` | Tất cả dòng cá nhân. | Cột `interval` map key JSON `'interval'` (int `> 0`). |
| 5 | `transactions` | `user_id == uid` | Tất cả dòng cá nhân. | Giữ `attachment_path` (metadata/path/data URI), `transfer` có `to_wallet_id != null` và `category_id == null`. |
| 6 | `budgets` | `user_id == uid` | Tất cả dòng cá nhân. | `start_month`: Drift `DateTime` ↔ Postgres `DATE` (`'YYYY-MM-DD'`); `alert_thresholds`: `List<int>` ↔ Postgres `JSONB`. |
| 7 | `saving_goals` | `user_id == uid` | Tất cả dòng cá nhân. | `target_amount > 0`, `current_amount >= 0`. |
| 8 | `saving_goal_contributions` | `user_id == uid` | Tất cả dòng cá nhân. | Phụ thuộc `saving_goals.id` và tùy chọn `wallets.id`. |
| 9 | `split_bills` | `user_id == uid` | Tất cả dòng cá nhân. | Phụ thuộc tùy chọn `transactions.id`. |
| 10 | `split_bill_participants` | `user_id == uid` | Tất cả dòng cá nhân. | Phụ thuộc `split_bills.id`. |
| 11 | `ai_chat_messages` | `user_id == uid` | Tất cả dòng cá nhân. | `role` thuộc `'user' \| 'assistant'`. |

### 3.2. Thứ tự Dọn Dữ liệu Khi Đăng xuất (Con → Cha)

Khi hoàn tất đăng xuất (`SyncDao.clearUserData()`), bật `PRAGMA foreign_keys = ON` đòi hỏi xóa cứng dữ liệu cá nhân cục bộ theo thứ tự ngược lại trong **1 transaction Drift duy nhất**:

1. `split_bill_participants`
2. `split_bills`
3. `saving_goal_contributions`
4. `saving_goals`
5. `budgets`
6. `transactions`
7. `recurring_rules`
8. `categories` (`WHERE is_default = FALSE` — **giữ nguyên** 11 danh mục mặc định hệ thống)
9. `wallets`
10. `ai_chat_messages`
11. `profiles`

---

## 4. Quy hoạch Khóa `app_settings` (Cục bộ)

| Nhóm | Key | Giá trị | Hành vi khi Đăng xuất |
| --- | --- | --- | --- |
| Phiên & Đồng bộ (`001`) | `auth_session_mode` | `'guest'` \| `'authenticated'` | **Xóa** |
| Phiên & Đồng bộ (`001`) | `auth_cached_session` | JSON `{userId, email, displayName, provider}` | **Xóa** |
| Phiên & Đồng bộ (`001`) | `sync_last_synced_at` | Chuỗi UTC ISO-8601 | **Xóa** |
| Phiên & Đồng bộ (`001`) | `sync_last_error` | Thông báo lỗi đồng bộ gần nhất (nếu có) | **Xóa** |
| Thói quen nhập liệu (`011`) | `last_expense_wallet_id`, `last_expense_category_id`, `last_income_wallet_id`, `last_income_category_id`, `last_transfer_wallet_id`, `last_transfer_to_wallet_id` | UUID ví/danh mục gần nhất | **Xóa** (tránh lộ/tham chiếu sai ví của tài khoản trước) |
| Tùy chọn thiết bị (`Foundation`, `012`) | `theme_mode`, `pin_hash`, `biometric_enabled`, `reminder_*` | Cấu hình giao diện & khóa máy | **Giữ nguyên** (FR-022). *(Lưu ý: `ThemeModeNotifier` trong `lib/core/theme/app_theme.dart` hiện đang lưu in-memory và chưa ghi vào `app_settings`; `SyncDao.clearUserData()` vẫn giữ nguyên khóa `theme_mode` và các khóa thiết bị để tương thích khi tính năng lưu theme/`012` được bổ sung).* |

---

## 5. Sơ đồ Chuyển Trạng thái (State Transitions)

### 5.1. Vòng đời Phiên Xác thực (`AuthStatus`)

```mermaid
stateDiagram-v2
    [*] --> initializing
    initializing --> guest : "app_settings = guest"
    initializing --> authenticated : "Co session cached hoac Supabase"
    initializing --> unauthenticated : "Chua co phien"

    unauthenticated --> guest : "Chon Dung thu Guest"
    unauthenticated --> authenticated : "Dang nhap / Dang ky / OAuth thanh cong"

    guest --> authenticated : "Nang cap Guest -> Tai khoan thanh cong"

    authenticated --> unauthenticated : "Dang xuat & don sach du lieu"
```

### 5.2. Trạng thái Đồng bộ (`SyncPhase`)

```mermaid
stateDiagram-v2
    [*] --> unconfigured : "Thieu SUPABASE_URL / ANON_KEY"
    [*] --> idle : "Da dang nhap & san sang"

    idle --> syncing : "Login / Reconnect / Resume / Realtime / Bam Dong bo ngay"
    idle --> offline : "Mat mang hoac co pending khi offline"

    syncing --> synced : "Pull + Push thanh cong (pending = 0)"
    syncing --> offline : "Mat ket noi giua phien"
    syncing --> error : "Loi timeout / server / du lieu"

    synced --> syncing : "Co thay doi moi hoac Realtime event"
    synced --> offline : "Mat ket noi mang"

    offline --> syncing : "Mang khoi phuc hoac bam Dong bo ngay"
    error --> syncing : "Thu lai / Mang khoi phuc"
```

# Interface & Provider Contracts: `001-auth-cloud-sync`

**Feature**: Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây  
**Branch**: `feat/duong-auth-sync` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

Tài liệu này định nghĩa các hợp đồng (contracts) công khai của module `001-auth-cloud-sync` để tích hợp sạch với `010`, `011`, và các module kế tiếp (`012`, `020`, `021`, `022`, `002`, `003`).

---

## 1. Core Abstractions (`lib/core/`)

### 1.1. `SupabaseGateway` (`lib/core/supabase/supabase_gateway.dart`)

Đóng gói toàn bộ tương tác với `supabase_flutter` và mọi phụ thuộc nền tảng (`kIsWeb`, `Uri.base.origin`, `LaunchMode`, đọc lỗi callback `otp_expired`/`access_denied` từ `Uri.base` trên Web hoặc stream lỗi trên Android) để hỗ trợ mock unit test và fallback an toàn khi `AppConfig.isSupabaseConfigured == false`.

> `AuthChangeSnapshot` mang thêm hai trường tùy chọn `errorCode` (`String?`) và `errorMessage` (`String?`) để chuyển tiếp lỗi deep link hết hạn (`otp_expired` / `access_denied`) về lớp trình bày.

```dart
abstract interface class SupabaseGateway {
  bool get isAvailable;
  AuthSessionSnapshot? get currentSession;
  Stream<AuthChangeSnapshot> get onAuthStateChange;

  Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthActionResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  Future<void> resendVerificationEmail(String email);
  Future<void> sendPasswordResetEmail(String email);
  Future<void> updatePassword(String newPassword);
  Future<void> signInWithGoogleOAuth({String? redirectTo});
  Future<void> signOut();

  /// Truy vấn bằng `gte` (`updated_at >= updatedAtOrAfterUtc`, cửa sổ overlap 5s
  /// tính từ watermark `max(server updated_at)`) khi `updatedAtOrAfterUtc != null`.
  Future<List<Map<String, dynamic>>> pullTableUpdatedAfter({
    required String tableName,
    required String userId,
    DateTime? updatedAtOrAfterUtc,
  });

  Future<List<Map<String, dynamic>>> upsertTableRows({
    required String tableName,
    required List<Map<String, dynamic>> rows,
  });

  RealtimeChannelHandle subscribeUserSyncChanges({
    required String userId,
    required void Function() onDatabaseChanged,
  });
}
```

### 1.2. `NetworkStatusService` (`lib/core/platform/network_status_service.dart`)

```dart
abstract interface class NetworkStatusService {
  Future<bool> isOnline();
  Stream<bool> watchIsOnline();
}
```

---

## 2. Database DAOs Mới (`lib/core/database/daos/`)

### 2.1. `ProfilesDao` (`lib/core/database/daos/profiles_dao.dart`)

- `Stream<Profile?> watchById(String id)`
- `Future<Profile?> getById(String id)`
- `Future<void> upsertLocalProfile({required String id, String? displayName, String currency = 'VND', String locale = 'vi_VN', SyncStatus syncStatus = SyncStatus.pending, DateTime? updatedAtUtc})` *(mặc định `nowUtc`; truyền `epoch(0)` UTC cho fallback khởi tạo khi chưa có hồ sơ cục bộ để không đè hồ sơ cloud khi Pull-First LWW)*
- `Future<void> updateDisplayName({required String id, required String displayName})` *(cập nhật `updatedAt = nowUtc` và `syncStatus = SyncStatus.pending`)*

### 2.2. `SyncDao` (`lib/core/database/daos/sync_dao.dart`)

- `Future<int> claimGuestData(String userId)` — Gán `userId`, `syncStatus = pending`, `updatedAt = nowUtc` trong 1 transaction cho mọi bản ghi cá nhân có `userId IS NULL` (trừ `categories.isDefault == true`). Trả về tổng số bản ghi đã gắn.
- `Future<int> countPendingChanges({String? userId})` — Đếm tổng bản ghi `syncStatus = pending` across 11 bảng đồng bộ (không đếm `categories.isDefault == true`).
- `Stream<int> watchPendingCount({String? userId})` — Stream reactive phát hiện bất kỳ thay đổi `pending` mới nào trong Drift.
- `Future<int> countConflictChanges({String? userId})` — Đếm bản ghi bị đánh dấu `syncStatus = conflict`.
- `Future<List<Map<String, dynamic>>> getPendingRowsForTable({required String tableName, required String userId})` — Đọc theo định dạng chuẩn Supabase JSON (UTC timestamps, `YYYY-MM-DD` cho `start_month`, `List<int>` cho `alert_thresholds`).
- `Future<SyncPullStats> applyPulledRows({required String tableName, required String userId, required List<Map<String, dynamic>> remoteRows})` — Trả về `SyncPullStats` (gồm `pulledCount`, `appliedCount`, `conflictCount`, `maxServerUpdatedAt`). Thực thi LWW so sánh UTC `updated_at` cho từng bản ghi; giữ nguyên an toàn bằng `try/catch` từng dòng và kiểm tra cả lỗi FK vật lý lẫn bất nhất cha bị soft-delete (`deleted_at != null`) vs con active (`deleted_at == null`) để đánh dấu `conflict` an toàn từng dòng.
- `Future<void> markRowsSynced({required String tableName, required List<Map<String, dynamic>> serverRows, required DateTime syncedAtUtc})` — Cập nhật `updatedAt` chuẩn server từ phản hồi `upsert().select()`, đặt `syncStatus = synced` và `lastSyncedAt = syncedAtUtc`.
- `Future<void> markRowConflict({required String tableName, required String rowId})`
- `Future<void> clearUserData()` — Xóa dữ liệu cá nhân theo thứ tự **con → cha** trong 1 transaction (giữ nguyên 11 danh mục `is_default = true`), đồng thời xóa key phiên/sync và key `last_*` trong `app_settings` (giữ nguyên `theme_mode`, `pin_hash`, `biometric_enabled`, `reminder_*`).

---

## 3. Domain Repositories (`lib/features/auth/domain/` & `lib/features/sync/domain/`)

### 3.1. `AuthRepository`

- `Future<AuthSession> loadInitialSession()` — Đọc tức thì từ `app_settings` và `SupabaseGateway.currentSession` (không block mạng khi offline).
- `Stream<AuthSession> watchSession()`
- `Future<Result<AuthSession>> enterGuestMode()`
- `Future<Result<AuthSession>> signInWithEmail({required String email, required String password})`
- `Future<Result<AuthSignUpOutcome>> signUpWithEmail({required String email, required String password, String? displayName})`
- `Future<Result<void>> resendVerificationEmail(String email)`
- `Future<Result<void>> sendPasswordResetEmail(String email)`
- `Future<Result<void>> updatePassword(String newPassword)`
- `Future<Result<void>> startGoogleOAuth()`
- `Future<Result<void>> signOut()` — Chỉ thực hiện `SupabaseGateway.signOut()` (bọc `try/catch`) và `SyncDao.clearUserData()` rồi đưa phiên về `unauthenticated` (`isPasswordRecovery = false`), KHÔNG phụ thuộc vào `SyncRepository` hay `SyncController` để tránh vòng lặp phụ thuộc (circular dependency).

### 3.2. `ProfileRepository`

- `Stream<UserProfileModel?> watchProfile(String userId)`
- `Future<Result<UserProfileModel>> ensureProfile({required String userId, String? displayName, bool isExplicitUserInput = false})` — Nếu local chưa có hồ sơ và `isExplicitUserInput == false`, seed `updatedAt = epoch(0)` UTC (`pending`) để cloud profile hiện có thắng LWW khi Pull; nếu `isExplicitUserInput == true`, dùng `nowUtc`.
- `Future<Result<UserProfileModel>> updateDisplayName({required String userId, required String displayName})`

### 3.3. `SyncRepository`

- `Stream<int> watchPendingCount(String? userId)`
- `Future<int> getPendingCount(String? userId)`
- `Future<DateTime?> getLastSyncedAt()`
- `Future<String?> getLastSyncError()`
- `Future<Result<SyncBatchOutcome>> syncAll({required String userId, bool pullOnly = false})` — Thực thi **Claim → Pull-First LWW → Push (11 bảng theo thứ tự cha → con)**.

---

## 4. Public Riverpod Providers (API dùng chung toàn app)

### 4.1. Auth & Profile Providers (`lib/features/auth/presentation/providers/auth_providers.dart`)

| Provider | Kiểu | Mục đích & Hợp đồng sử dụng |
| --- | --- | --- |
| `authSessionProvider` | `NotifierProvider<AuthSessionController, AuthSession>` | Nguồn chân lý về `AuthSession` (`initializing`, `unauthenticated`, `guest`, `authenticated`). Dùng cho `GoRouter` guard, màn hình Cài đặt và các luồng nâng cấp Guest. `AuthSessionController.signOut({SignOutChoice choice = SignOutChoice.discardAndSignOut, Future<Result<void>> Function()? onSyncBeforeSignOut})` điều phối 3 lựa chọn `SignOutChoice` (với `syncAndSignOut`, UI truyền callback `() => ref.read(syncControllerProvider.notifier).syncNow()` hoặc fallback `syncRepositoryProvider.syncAll`; nếu thất bại thì dừng đăng xuất; nếu thành công mới gọi `authRepository.signOut()`). |
| `currentUserIdProvider` | `Provider<String?>` | Trả về `userId` nếu `authenticated`, trả `null` nếu `guest` hoặc `unauthenticated`. Các feature `010`, `011`, `012`, `020`–`022`, `002`, `003` đọc provider này để gắn `user_id` khi tạo bản ghi mới. |
| `userProfileProvider` | `StreamProvider<UserProfileModel?>` | Trả về hồ sơ cá nhân theo `currentUserIdProvider` (hoặc `null` khi ở chế độ Guest). |

### 4.2. Sync & Connectivity Providers (`lib/features/sync/presentation/providers/sync_providers.dart`)

| Provider | Kiểu | Mục đích & Hợp đồng sử dụng |
| --- | --- | --- |
| `isOnlineProvider` | `StreamProvider<bool>` | Trạng thái kết nối mạng hiện tại (kết hợp `NetworkStatusService`). |
| `pendingSyncCountProvider` | `StreamProvider<int>` | Số lượng bản ghi cục bộ đang chờ đồng bộ (`sync_status = pending`). |
| `syncControllerProvider` | `NotifierProvider<SyncController, SyncStateSnapshot>` | Điều phối auto-sync (login, reconnect, app resume, pending DB changes, Realtime), khóa mutex chống chạy chồng chéo, và cung cấp `syncNow()` cho nút `"Đồng bộ ngay"` trong Cài đặt. `SyncController` lắng nghe `authSessionProvider` theo phụ thuộc 1 chiều (`sync -> auth`): khi `status != authenticated`, short-circuit không mở DB/`connectivity_plus`, đồng thời tự động đóng Realtime channel và hủy debounce timer ngay khi rời trạng thái `authenticated`. |

---

## 5. Hợp đồng Tích hợp với `010` và `011`

Để giữ tương thích ngược hoàn toàn với 68 test hiện tại của `010` và `011` mà vẫn gán `user_id` đúng chuẩn khi đã đăng nhập:
- Thêm tham số tùy chọn `String? Function()? currentUserIdGetter` vào constructor của:
  - `DriftWalletRepository(AppDatabase db, {String? Function()? currentUserIdGetter})`
  - `DriftCategoryRepository(AppDatabase db, {String? Function()? currentUserIdGetter})`
  - `DriftTransactionRepository(AppDatabase db, {String? Function()? currentUserIdGetter})`
- Trong `walletRepositoryProvider`, `categoryRepositoryProvider`, `transactionRepositoryProvider`, tiêm `currentUserIdGetter: () => ref.read(currentUserIdProvider)`.
- Mặc định khi không truyền tham số (trong unit test cũ), `currentUserIdGetter?.call()` trả về `null`.

---

## 6. Router Contracts (`lib/core/router/routes.dart` & `app_router.dart`)

| Route Constant | Path | Query Params | Quyền truy cập |
| --- | --- | --- | --- |
| `AppRoutes.splash` | `/splash` | — | Chỉ khi `AuthStatus.initializing` |
| `AppRoutes.auth` | `/auth` | `mode=login\|signup\|upgrade` | `unauthenticated`, hoặc `guest` khi `mode=upgrade` |
| `AppRoutes.forgotPassword` | `/auth/forgot-password` | `email=...` | `unauthenticated` hoặc `guest` |
| `AppRoutes.verifyEmail` | `/auth/verify-email` | `email=...` | `unauthenticated` hoặc `guest` |
| `AppRoutes.resetPassword` | `/auth/reset-password` | — | `authenticated` (hoặc callback recovery) khi `AuthSession.isPasswordRecovery == true` (được miễn quy tắc redirect `/auth* -> /` và tự động giữ tại `/auth/reset-password` cho tới khi `updatePassword()` xong hoặc `signOut()`) |

---

## 7. Migration Contract (`supabase/migrations/20261223000002_enable_realtime.sql`)

- Không chỉnh sửa `supabase/migrations/20261220000001_initial_schema.sql` hay `supabase/seed.sql`.
- Migration mới thực hiện thao tác idempotent (kiểm tra `pg_publication_tables` trước khi `ALTER PUBLICATION supabase_realtime ADD TABLE ...`) cho đủ 11 bảng đồng bộ:
  `profiles`, `wallets`, `categories`, `recurring_rules`, `transactions`, `budgets`, `saving_goals`, `saving_goal_contributions`, `split_bills`, `split_bill_participants`, `ai_chat_messages`.

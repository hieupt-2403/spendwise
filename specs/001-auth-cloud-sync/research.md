# Technical Research: `001-auth-cloud-sync`

**Feature**: Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây  
**Branch**: `feat/duong-auth-sync` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

---

## 1. SDK Backend & Phát hiện Trạng thái Mạng

- **Decision**: Sử dụng `supabase_flutter` (Auth Email/Password, PKCE Google OAuth, PostgREST, Supabase Realtime, khôi phục phiên tự động) kết hợp `connectivity_plus` (lắng nghe thay đổi kết nối mạng trên Android và Web). Toàn bộ lời gọi SDK được đóng gói phía sau hai interface trừu tượng `SupabaseGateway` (`lib/core/supabase/supabase_gateway.dart`) và `NetworkStatusService` (`lib/core/platform/network_status_service.dart`). Không thêm `google_sign_in` hay thư viện HTTP/storage trùng lặp.
- **Rationale**:
  - Hiến pháp (Nguyên tắc I, III, IV) quy định backend dùng Supabase, không cài hai package trùng chức năng và mọi phụ thuộc nền tảng/external SDK cần lớp abstraction để có fallback an toàn và dễ unit test.
  - `supabase_flutter` hỗ trợ sẵn cả Android và Web (lưu session vào `SharedPreferences` trên mobile và `localStorage` trên Web), đồng bộ dữ liệu qua PostgREST và WebSocket Realtime trong một SDK duy nhất.
  - `connectivity_plus` nhẹ, hỗ trợ Android & Web (`navigator.onLine` / NetworkInformation) và kết hợp kiểm tra DNS/socket/HTTP thực tế nhẹ (chỉ trên non-Web hoặc khi gọi API) để nhận diện chính xác trạng thái khôi phục mạng.
- **Alternatives considered**:
  - Dùng `google_sign_in` native + `signInWithIdToken`: tốn thêm cấu hình SHA-1/OAuth Client ID riêng cho Android, vẫn cần luồng riêng cho Web, tăng diện tích lỗi trên máy dev/chấm bài.
  - Tự viết HTTP client bằng `http`/`dio` gọi REST & WebSocket Supabase: tốn công tự xử lý JWT refresh, PKCE, RLS header và reconnect Realtime.

---

## 2. Google OAuth trên Android & Web và Xử lý Hủy / Chặn Popup (FR-009, FR-010)

- **Decision**: Sử dụng `signInWithOAuth(OAuthProvider.google, redirectTo: ...)` với `AuthFlowType.pkce`. Mọi phụ thuộc nền tảng (`kIsWeb`, `Uri.base.origin`, `LaunchMode`, đọc lỗi callback URI) được đóng gói hoàn toàn bên trong `lib/core/supabase/supabase_gateway.dart` (Hiến pháp Nguyên tắc IV).
  - **Trên Web (`kIsWeb == true`)**: `redirectTo` dùng `Uri.base.origin` (ví dụ `http://localhost:PORT` khi chạy dev hoặc origin deploy thực tế). Mặc định chuyển hướng cùng tab (`LaunchMode.platformDefault`) để tránh bị trình duyệt chặn popup; nếu popup/redirect trả lỗi hoặc vượt timeout `15s`, `AuthSessionController` tắt trạng thái loading ngay và hiển thị hướng dẫn tiếng Việt thân thiện.
  - **Trên Android (`!kIsWeb`)**: Dùng `LaunchMode.externalApplication` (Custom Tabs) với deep link `io.spendwise.app://login-callback/` khai báo `<intent-filter>` trong `android/app/src/main/AndroidManifest.xml` (cấu hình `android:launchMode="singleTop"` đã có sẵn), đồng thời bổ sung `<intent>` `ACTION_VIEW` cho `https` trong thẻ `<queries>` (bắt buộc trên Android 11+ / API 30+ để mở Custom Tabs / `url_launcher`).
  - **Phát hiện người dùng hủy OAuth trên Android**: Lưu trạng thái `isOAuthInProgress = true` trước khi mở trình duyệt. Khi `WidgetsBindingObserver.didChangeAppLifecycleState(AppLifecycleState.resumed)` kích hoạt lại app, chờ cửa sổ ân hạn `1500ms` để `onAuthStateChange` xử lý callback PKCE nếu thành công; nếu hết `1500ms` vẫn chưa có session hợp lệ, đặt lại `isOAuthInProgress = false`, tắt spinner và thông báo `"Bạn đã hủy đăng nhập bằng Google."`.
  - **Xử lý liên kết xác minh/đặt lại mật khẩu hết hạn (`FR-008`, Edge Case 6)**: `SupabaseGateway` kiểm tra lỗi callback từ URI (`error`, `error_code=otp_expired`/`access_denied`, `error_description` trong query/fragment của `Uri.base` trên Web hoặc lỗi từ stream `onAuthStateChange` trên Android) và phát sự kiện lỗi có cấu trúc trong `AuthChangeSnapshot` để UI hiển thị thông báo tiếng Việt thân thiện kèm nút gửi lại email.
- **Rationale**: Trên Android, khi người dùng bấm nút Back đóng Custom Tabs trong lúc đang chọn tài khoản Google, SDK không ném exception mà app chỉ nhận sự kiện `resumed`; nếu không có lifecycle guard + grace window, nút đăng nhập sẽ bị treo loading vĩnh viễn (vi phạm FR-010).
- **Alternatives considered**:
  - Chờ vô thời hạn sự kiện `onAuthStateChange`: làm treo nút `"Đang xử lý..."` khi user hủy giữa chừng.
  - Dùng `inAppWebView`: Google chặn OAuth bên trong WebView nhúng (disallowed_useragent).

---

## 3. Khởi động Ngoại tuyến & Môi trường Chưa Cấu hình (FR-002, FR-023)

- **Decision**:
  1. Trong `main.dart`, chỉ gọi `Supabase.initialize(...)` khi `AppConfig.isSupabaseConfigured == true`, bọc hoàn toàn trong `try/catch` với timeout khởi tạo ngắn (không chặn `runApp` khi mất mạng). Nếu chưa cấu hình hoặc khởi tạo lỗi, ghi nhận `isSupabaseReady = false` và ứng dụng vẫn chạy bình thường ở chế độ cục bộ / Guest.
  2. Lưu snapshot phiên tối giản tại Drift `app_settings` gồm:
     - `auth_session_mode`: `'guest'` | `'authenticated'` (không có key = chưa từng chọn phiên → hiển thị `/auth`).
     - `auth_cached_session`: JSON `{userId, email, displayName, provider}` cập nhật mỗi khi đăng nhập/cập nhật hồ sơ thành công và xóa sạch khi đăng xuất.
  3. Khi mở app offline: `AuthSessionController` đọc tức thì từ `app_settings` (và từ `SupabaseGateway.currentSession` nếu có) để quyết định điều hướng ngay trong `< 100ms` vào `/` mà không cần gọi mạng xác minh lại trước khi vào màn hình chính.
- **Rationale**: Đáp ứng FR-002 (mở lại app khi offline vẫn giữ phiên Guest hoặc phiên đã đăng nhập để vào thẳng `/`) và FR-023 (môi trường thiếu `.env` vẫn chạy Guest không crash, các nút cloud báo trạng thái chưa cấu hình thân thiện).
- **Alternatives considered**:
  - Chờ `Supabase.instance.client.auth.getUser()` khi khởi động: gây treo màn hình Splash hoặc đá nhầm người dùng đã đăng nhập về `/auth` khi mất mạng.

---

## 4. Chiến lược Đồng bộ 2 chiều, LWW & Xử lý Trigger `set_updated_at()` (FR-015..FR-019)

- **Decision**: Áp dụng chu trình **Claim Orphaned → Pull-First + Local LWW Merge → Push (theo thứ tự FK) → Server Timestamp Reconcile** chạy tuần tự dưới mutex khóa đồng bộ (chỉ 1 chu trình sync chạy tại một thời điểm; yêu cầu mới xếp hàng gộp thành 1 lượt kế tiếp).
  1. **Claim Orphaned Records (`SyncDao.claimGuestData(uid)`) & Khởi tạo Hồ sơ (`ensureProfile`)**: Trong 1 transaction Drift, gán `user_id = uid`, `sync_status = pending`, `updated_at = nowUtc` cho mọi bản ghi cá nhân có `user_id IS NULL` ở 10 bảng sở hữu user (trừ bảng `categories` có `is_default = true`, giữ `user_id = NULL` theo constraint `chk_categories_default_owner`). Khi đăng nhập tài khoản đã có hoặc Google OAuth trên thiết bị mới chưa có dòng `profiles` cục bộ (không phải người dùng tự nhập `displayName` mới), `ensureProfile` tạo fallback cục bộ với `updated_at = epoch(0)` UTC (`DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)`) và `sync_status = pending` để bước Pull-First LWW luôn ưu tiên giữ hồ sơ cloud hiện có (`remote.updatedAt > epoch(0)`), trong khi tài khoản hoàn toàn mới chưa có dòng cloud vẫn được Push lên bình thường; chỉ gán `updated_at = nowUtc` khi người dùng chủ động nhập/sửa `displayName`.
  2. **Pull-First + LWW Merge & Server Watermark**: Tính mốc truy vấn `pullSince = lastSyncedAt - 5s` (cửa sổ overlap `5 giây` nhằm tránh bỏ sót bản ghi khi đồng hồ thiết bị chạy nhanh hơn Postgres `NOW()`, an toàn vì `applyPulledRows` LWW là idempotent). Truy vấn từng bảng trong 11 bảng theo thứ tự cha → con với điều kiện `updated_at >= pullSince` (hoặc toàn bộ ở lần sync đầu của thiết bị), lọc `user_id = uid` (riêng `categories` lọc `user_id = uid AND is_default = false`, riêng `profiles` lọc `id = uid`). Với mỗi bản ghi kéo về:
     - Nếu local chưa có → chèn vào Drift với `sync_status = synced`.
     - Nếu local đang `synced` → cập nhật bản ghi local và giữ `sync_status = synced`.
     - Nếu local đang `pending` (có chỉnh sửa offline chưa đẩy): so sánh `remote.updatedAt` (UTC) và `local.updatedAt` (UTC). Nếu `remote.updatedAt > local.updatedAt` → bản remote thắng (ghi đè local, đặt `synced`); ngược lại giữ bản local ở trạng thái `pending` để đẩy ở bước Push.
  3. **Push theo thứ tự phụ thuộc FK & Reconcile Watermark**: Duyệt 11 bảng theo thứ tự cha → con, lấy các dòng `sync_status = 'pending'` (và `user_id = uid`, riêng `profiles` kiểm tra `id = uid`), gửi `.upsert(rows, onConflict: 'id').select()`. Dùng `updated_at` từ kết quả server trả về để cập nhật lại bản ghi Drift cục bộ cùng `sync_status = synced`. Cập nhật `sync_last_synced_at` từ `max(maxPulledServerUpdatedAt, maxPushedServerUpdatedAt)` (tuyệt đối không tiến vượt đồng hồ Postgres; nếu cả Pull và Push trả về 0 dòng thì giữ nguyên watermark cũ, hoặc ở lần sync rỗng đầu tiên lưu `nowUtc - 5s`).
  4. **An toàn lỗi từng dòng, FK & Ràng buộc Cha-Con Xóa mềm**: Vì xóa mềm (`deleted_at != null`) giữ lại dòng cha nên `PRAGMA foreign_keys = ON` không tự báo lỗi FK; do đó `applyPulledRows` phải kiểm tra tường minh quan hệ cha-con xóa mềm: (a) nếu bản ghi con kéo về đang active (`deleted_at == null`) nhưng bản ghi cha bắt buộc đã bị xóa mềm (`deleted_at != null`) hoặc thiếu ở local → đánh dấu bản ghi con `sync_status = conflict` mà không tạo con mồ côi làm lệch số dư; (b) nếu bản ghi cha kéo về có `deleted_at != null` thắng LWW trong khi local còn bản ghi con `pending` đang active → đánh dấu các bản ghi con xung đột đó là `sync_status = conflict` an toàn. Mọi ngoại lệ constraint/tham chiếu khác ở bước Pull/Push cũng được bắt ở mức từng dòng để đánh dấu `sync_status = conflict`, không làm gãy batch và tránh lặp vô hạn.
- **Rationale**:
  - `supabase/migrations/20261220000001_initial_schema.sql` có trigger `BEFORE UPDATE` gọi `public.set_updated_at()` gán `NEW.updated_at = NOW()`. Nếu Push trước Pull, bản sửa offline cũ hơn sẽ kích hoạt trigger trên server thành timestamp `NOW()` và vô tình đè mất bản sửa mới hơn của thiết bị khác.
  - Kéo Pull trước rồi so sánh LWW tại local giải quyết triệt để vấn đề trigger server mà vẫn giữ nguyên `20261220000001_initial_schema.sql` không cần sửa lại trigger cũ.
- **Alternatives considered**:
  - Push trước rồi Pull: làm mất cập nhật mới hơn trên server vì trigger `set_updated_at()` ghi đè `updated_at = NOW()`.
  - Không dùng `.select()` sau `upsert`: `last_synced_at` và `local.updated_at` có thể lệch đồng hồ thiết bị so với `NOW()` của Postgres, khiến lần Pull kế tiếp bỏ sót hoặc kéo lại dư bản ghi.

---

## 5. Supabase Realtime & Tự động Kích hoạt Đồng bộ (FR-017, FR-018)

- **Decision**:
  - **Migration cộng thêm (không sửa file cũ)**: Tạo `supabase/migrations/20261223000002_enable_realtime.sql` sử dụng khối `DO $$ ... END $$;` an toàn (idempotent) thêm 11 bảng đồng bộ vào publication `supabase_realtime`, đồng thời giữ nguyên `AppDatabase.schemaVersion = 1` ở Drift.
  - **Realtime Subscription**: Khi đã đăng nhập và online, `SyncController` mở **1 channel duy nhất** `spendwise-sync-$userId` lắng nghe `PostgresChangeEvent.all` trên schema `public` cho các bảng đồng bộ. Khi nhận sự kiện (với `debounce 300ms`), kích hoạt incremental Pull (`pullOnly`) để đảm bảo áp dụng đúng thứ tự cha → con và quy tắc LWW.
  - **Auto-push thay đổi cục bộ**: `SyncDao.watchPendingCount()` đếm tổng số dòng `sync_status = pending` trên 11 bảng (loại trừ `categories.is_default = true`). Khi số lượng > 0 và thiết bị đang online + đã đăng nhập, `SyncController` kích hoạt sync sau `debounce 800ms`. Ngoài ra kích hoạt sync tại 4 điểm: (1) ngay sau đăng nhập/nâng cấp Guest, (2) khi `isOnlineProvider` chuyển từ `false → true`, (3) khi app quay về `AppLifecycleState.resumed`, (4) khi bấm nút `"Đồng bộ ngay"` trong Cài đặt.
- **Rationale**: Dùng 1 channel + trigger incremental Pull theo thứ tự cha → con ngăn hoàn toàn lỗi FK khi giao dịch mới và ví mới được tạo gần như đồng thời trên thiết bị kia; lắng nghe qua `SyncDao.watchPendingCount()` giúp tự động đồng bộ mọi thay đổi từ module `010`, `011`, `012`, `020`–`022` mà không cần sửa màn hình nghiệp vụ của thành viên khác.
- **Alternatives considered**:
  - Upsert trực tiếp payload từ WebSocket event vào Drift từng bảng rời rạc: có thể làm giao dịch đến trước ví cha và văng lỗi `PRAGMA foreign_keys = ON`.
  - Bắt từng DAO/Repository gọi `syncService.scheduleSync()`: tạo coupling chéo sang toàn bộ module của Hiếu và Kiên.

---

## 6. Chuyển đổi Kiểu dữ liệu Drift ↔ PostgreSQL

- **Decision**: Tập trung toàn bộ logic serialize/deserialize trong `SyncTableMapper` (`lib/features/sync/data/sync_table_mapper.dart`):
  - **Timestamp (`created_at`, `updated_at`, `deleted_at`, `occurred_at`, `start_date`, `end_date`, `next_run_at`, `target_date`, `contributed_at`)**: Chuyển sang `.toUtc().toIso8601String()` khi Push; parse từ chuỗi ISO-8601 của Postgres qua `DateTime.parse(val).toUtc()` khi Pull.
  - **`budgets.start_month`**: PostgreSQL dùng kiểu `DATE`, Drift dùng `DateTime`. Khi Push gửi chuỗi `'YYYY-MM-DD'` theo ngày đầu tháng UTC; khi Pull parse bằng `DateTime.parse('${val}T00:00:00.000Z')` (hoặc hỗ trợ cả chuỗi ISO đầy đủ).
  - **`budgets.alert_thresholds`**: PostgreSQL dùng `JSONB`, Drift dùng `IntListJsonConverter` (`List<int>`). Khi Push truyền `List<int>` (ví dụ `[80, 100]`); khi Pull xử lý cả `List<dynamic>` lẫn `String` JSON.
  - **`recurring_rules.interval`**: JSON key là `'interval'` (khớp tên cột PostgreSQL `"interval"` và Drift `interval`).
  - **`profiles`**: Không có cột `user_id`; khóa chính `id` trùng `auth.uid()`.
  - **`categories`**: Luôn bỏ qua bản ghi có `is_default == true` khi Claim Guest, Push, Pull và Clear khi đăng xuất.
- **Rationale**: Ngăn lỗi mismatch kiểu `DATE` / `JSONB` / múi giờ giữa SQLite và PostgreSQL khi đồng bộ đa thiết bị.
- **Alternatives considered**: Lưu mọi cột ngày dạng text tự do hoặc thay đổi kiểu bảng Drift (vi phạm quy tắc giữ `schemaVersion = 1` ở giai đoạn này).

---

## 7. Tích hợp `010`/`011`, `GoRouter` Redirect & Đăng xuất An toàn (FR-001..FR-004, FR-021..FR-022)

- **Decision**:
  1. **Gắn `userId` tự động cho bản ghi mới ở `010`/`011`**: Cung cấp `currentUserIdProvider` (`String?`). Truyền tham số tùy chọn `String? Function()? currentUserIdGetter` (mặc định trả `null` để giữ nguyên 100% tương thích với unit test `010`/`011` hiện có) vào `DriftWalletRepository`, `DriftCategoryRepository`, `DriftTransactionRepository`. Khi chạy trong app thật, provider tiêm `() => ref.read(currentUserIdProvider)`. Nếu bất kỳ bảng nào chưa truyền `userId`, `claimGuestData(uid)` trước mỗi lượt Push vẫn đảm bảo gán đúng `user_id = uid`.
  2. **Router & Guard (`AppRouter`)**: Dùng `ChangeNotifier` (`_AuthRouterRefreshNotifier`) làm `refreshListenable` của `GoRouter` để phản ứng khi `authSessionProvider` thay đổi mà không khởi tạo lại `GoRouter`. Thêm các route:
     - `/splash`: Màn khởi động ngắn trong lúc `AuthStatus.initializing`.
     - `/auth`: Màn chào mừng & Đăng nhập / Đăng ký (hỗ trợ `?mode=login|signup|upgrade` và `?email=...`).
     - `/auth/forgot-password`: Khôi phục mật khẩu.
     - `/auth/verify-email`: Chờ xác minh email + gửi lại email xác nhận.
     - `/auth/reset-password`: Nhập mật khẩu mới khi mở liên kết khôi phục.
     - Logic redirect: khi `initializing` → `/splash`; khi `unauthenticated` → `/auth` (trừ các route `/auth/*`); khi `guest` → cho vào `/` và cho phép mở `/auth?mode=upgrade`, `/auth/forgot-password`, `/auth/verify-email` để nâng cấp tài khoản hoặc hỗ trợ xác thực; khi `authenticated`: nếu `session.isPasswordRecovery == true` → ép/giữ tại `/auth/reset-password` (không đá về `/`), ngược lại vào `/` (nếu đang ở `/splash` hoặc `/auth*` thì chuyển về `/`). Khi `updatePassword()` thành công hoặc `signOut()`, đặt lại `isPasswordRecovery = false`.
  3. **Kiểm thử hiện có (`test/widget_test.dart`)**: Khi triển khai, cập nhật `test/widget_test.dart` override `authSessionProvider` sang trạng thái Guest để giữ test cũ kiểm tra 5 tab khung & Widget Gallery tiếp tục pass.
  4. **Đăng xuất sạch dữ liệu cá nhân (`SyncDao.clearUserData()`)**: Trước khi đăng xuất, kiểm tra `countPendingChanges()`. Nếu `> 0`, hiển thị hộp thoại 3 lựa chọn (`SignOutChoice`: Đồng bộ ngay rồi đăng xuất / Hủy / Đăng xuất và bỏ thay đổi chưa đồng bộ). Khi xác nhận xóa: xóa dữ liệu theo thứ tự **con → cha** (tránh vi phạm `PRAGMA foreign_keys = ON`), xóa các key phiên/sync và `last_*` của người dùng trong `app_settings`, nhưng **giữ nguyên** 11 danh mục `is_default = true` và các key thiết bị (`theme_mode`, `pin_hash`, `biometric_enabled`, `reminder_*`).
- **Rationale**: Giữ nguyên kiến trúc hiện có của `010`/`011` với mức thay đổi tối thiểu, không phá vỡ 68 unit/widget test hiện hành và đảm bảo an toàn khóa ngoại khi dọn dữ liệu đổi tài khoản.
- **Alternatives considered**:
  - Rebuild `Provider<GoRouter>` mỗi khi `authSessionProvider` thay đổi: làm mất lịch sử navigation và gây giật màn hình khi cập nhật trạng thái auth.
  - Xóa file SQLite khi đăng xuất: không dùng được đồng bộ trên Web IndexedDB/WASM và làm mất 11 danh mục mặc định lẫn `theme_mode` / `pin_hash`.

---

## 8. Timeout, Retry & Thông báo Lỗi Tiếng Việt (FR-007, FR-023)

- **Decision**:
  - Thiết lập timeout cố định: **15 giây** cho mọi tác vụ Auth (đăng nhập, đăng ký, gửi lại email xác minh, đặt lại mật khẩu, lấy OAuth URL) và **20 giây** cho mỗi batch Sync (Pull/Push bảng).
  - Bổ sung helper `RetryPolicy` (`lib/core/supabase/retry_policy.dart`) thử lại tối đa **3 lần** với độ trễ tăng dần (`1s → 2s → 4s`) chỉ khi lỗi thuộc nhóm tạm thời (`TimeoutException`, `SocketException`, lỗi HTTP `5xx`/network); dừng ngay không retry với lỗi nghiệp vụ/xác thực (`400`, `401`, `403`, `422`, sai mật khẩu, email đã tồn tại).
  - Tạo `AuthErrorMapper` (`lib/features/auth/data/auth_error_mapper.dart`) ánh xạ `AuthException`, `PostgrestException` và lỗi hệ thống sang thông điệp tiếng Việt ngắn gọn, rõ hướng xử lý, tuyệt đối không in raw exception/stack trace ra UI.
- **Rationale**: Đáp ứng Nguyên tắc V (Zero-Crash) của Hiến pháp và FR-023 trong `spec.md`.
- **Alternatives considered**: Chỉ bọc `ErrorMapper.map()` chung: thông báo mặc định của `ErrorMapper` quá tổng quát (ví dụ không phân biệt được sai mật khẩu, chưa xác minh email, hay email đã tồn tại).

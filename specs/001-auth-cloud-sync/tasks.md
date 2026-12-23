---

description: "Task list for feature 001-auth-cloud-sync (Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây)"
---

# Tasks: Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây

**Input**: Design documents from `specs/001-auth-cloud-sync/` (`spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/auth_sync_contracts.md`, `quickstart.md`)

**Prerequisites**:
- Đã rebase nhánh `feat/duong-auth-sync` lên `dev` mới nhất (`010-wallets-categories` + `011-transactions-search-filter`).
- Chỉ cài đặt đúng 2 package đã được Team Lead phê duyệt: **`supabase_flutter`**, **`connectivity_plus`** (không cài `google_sign_in` hay thư viện trùng chức năng).
- Không thay đổi `AppDatabase.schemaVersion = 1` và không chỉnh sửa `supabase/migrations/20261220000001_initial_schema.sql`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Có thể thực hiện song song (khác tệp, không phụ thuộc task chưa hoàn thành).
- **[Story]**: Gắn nhãn User Story tương ứng trong `spec.md` (`[US1]`..`[US6]`); các phase Setup, Foundational và Polish không gắn nhãn story.
- Mọi task đều chỉ rõ đường dẫn tệp mục tiêu.

## Path Conventions

- Mã nguồn Flutter: `lib/` (`lib/core/`, `lib/features/<feature>/{domain,data,presentation}/`)
- Kiểm thử tự động: `test/`
- Cấu hình Android: `android/`
- Migration cơ sở dữ liệu đám mây: `supabase/migrations/`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Cài đặt 2 package đã duyệt, bổ sung migration Realtime và deep link OAuth Android, cùng lớp `RetryPolicy` dùng chung cho Auth và Sync.

- [x] T001 Chạy `flutter pub add supabase_flutter connectivity_plus` cập nhật `pubspec.yaml` và `pubspec.lock` (CHỈ 2 package được Team Lead phê duyệt; KHÔNG thêm `google_sign_in` hay thư viện trùng chức năng)
- [x] T002 [P] Tạo migration cộng thêm idempotent bật publication `supabase_realtime` (kiểm tra `pg_publication_tables` trước khi `ALTER PUBLICATION supabase_realtime ADD TABLE`) cho đủ 11 bảng đồng bộ (`profiles`, `wallets`, `categories`, `recurring_rules`, `transactions`, `budgets`, `saving_goals`, `saving_goal_contributions`, `split_bills`, `split_bill_participants`, `ai_chat_messages`) mà không sửa `supabase/migrations/20261220000001_initial_schema.sql` trong `supabase/migrations/20261223000002_enable_realtime.sql`
- [x] T003 [P] Bổ sung `<intent-filter>` deep link `io.spendwise.app://login-callback/` (`android:scheme="io.spendwise.app"`, `android:host="login-callback"`) vào `MainActivity` (`android:launchMode="singleTop"`), đồng thời bổ sung `<intent>` `ACTION_VIEW` với `android:scheme="https"` vào thẻ `<queries>` (bắt buộc cho Android 11+ / API 30+ mở Custom Tabs / `url_launcher`) trong `android/app/src/main/AndroidManifest.xml`
- [x] T004 [P] Triển khai `RetryPolicy` (timeout mặc định `15s` Auth / `20s` Sync, thử lại tối đa 3 lần theo exponential backoff `1s -> 2s -> 4s` chỉ cho lỗi mạng tạm thời `TimeoutException`/`SocketException`/HTTP `5xx`, dừng ngay với lỗi nghiệp vụ/xác thực `400`/`401`/`403`/`422`) trong `lib/core/supabase/retry_policy.dart`
- [x] T005 Viết unit test kiểm chứng timeout, backoff `1s -> 2s -> 4s`, tối đa 3 lần retry cho lỗi tạm thời và không retry lỗi `4xx` cho `RetryPolicy` trong `test/core/supabase/retry_policy_test.dart` (phụ thuộc T004)

**Checkpoint**: Hạ tầng dependency, migration Realtime, deep link Android và chính sách timeout/retry đã sẵn sàng.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Xây dựng các abstraction nền tảng (`NetworkStatusService`, `SupabaseGateway`), DAOs mới (`ProfilesDao`, `SyncDao`), domain models, router constants, mapper dữ liệu và khởi tạo Supabase an toàn trong `main.dart`.

**⚠️ CRITICAL**: Toàn bộ User Story (US1–US6) chỉ được triển khai sau khi Phase 2 hoàn tất.

- [x] T006 [P] Tạo abstraction `NetworkStatusService` (`isOnline()`, `watchIsOnline()`) và implementation dùng `connectivity_plus` hỗ trợ Android & Web (`kIsWeb`), đồng thời export trong `lib/core/platform/network_status_service.dart` và `lib/core/platform/platform_services.dart`
- [x] T007 [P] Tạo abstraction `SupabaseGateway` cùng các DTO (`AuthSessionSnapshot`, `AuthChangeSnapshot(errorCode, errorMessage)`, `AuthActionResult`, `RealtimeChannelHandle`), implementation gói `supabase_flutter` (timeout `15s` Auth / `20s` Sync, đóng gói toàn bộ `kIsWeb`/`Uri.base.origin`/`LaunchMode`, đọc lỗi callback URI như `error_code=otp_expired`/`access_denied` và dùng `gte` `>=` cho `pullTableUpdatedAfter`) và `UnavailableSupabaseGateway` fallback an toàn khi `AppConfig.isSupabaseConfigured == false` trong `lib/core/supabase/supabase_gateway.dart`
- [x] T008 [P] Tạo `ProfilesDao` (`watchById`, `getById`, `upsertLocalProfile` nhận thêm `DateTime? updatedAtUtc` mặc định `nowUtc` và hỗ trợ truyền `epoch(0)` UTC cho fallback khởi tạo với `currency = 'VND'`, `locale = 'vi_VN'`, `syncStatus = SyncStatus.pending`, `updateDisplayName` cập nhật `updatedAt = nowUtc` và `syncStatus = SyncStatus.pending`) trong `lib/core/database/daos/profiles_dao.dart`
- [x] T009 [P] Tạo `SyncTableMapper` định nghĩa thứ tự phụ thuộc cha → con 11 bảng (`profiles`, `wallets`, `categories`, `recurring_rules`, `transactions`, `budgets`, `saving_goals`, `saving_goal_contributions`, `split_bills`, `split_bill_participants`, `ai_chat_messages`) và thứ tự xóa con → cha, kèm serialize/deserialize UTC ISO-8601, `budgets.start_month` (`DateTime` ↔ Postgres `DATE` `'YYYY-MM-DD'`), `budgets.alert_thresholds` (`List<int>` ↔ Postgres `JSONB` `List<dynamic>`/`String`), `recurring_rules.interval` (`'interval'`), `profiles` (`id == uid`), bỏ qua `categories.is_default == true` trong `lib/features/sync/data/sync_table_mapper.dart`
- [x] T010 [P] Tạo domain models & enums `AuthStatus` (`initializing`, `unauthenticated`, `guest`, `authenticated`), `AuthProviderType` (`email`, `google`), `AuthSession` (`status`, `userId`, `email`, `displayName`, `provider`, `isEmailVerified`, `isFromCache`, `isPasswordRecovery` mặc định `false`; khi `status == authenticated` thì `userId != null && userId.isNotEmpty`, khi `status == guest` thì `userId == null`), `AuthSignUpOutcome` (`session`, `requiresEmailVerification`, `email`), `UserProfileModel` (`id`, `displayName`, `currency = 'VND'`, `locale = 'vi_VN'`, `createdAt`, `updatedAt`, `deletedAt`), `SignOutChoice` (`syncAndSignOut`, `cancel`, `discardAndSignOut`) trong `lib/features/auth/domain/auth_models.dart`
- [x] T011 [P] Tạo `AuthErrorMapper` ánh xạ `AuthException`, `PostgrestException`, `TimeoutException`, `SocketException` và lỗi chưa cấu hình sang `AppException` thông báo tiếng Việt thân thiện (tuyệt đối không lộ raw exception/stack trace) trong `lib/features/auth/data/auth_error_mapper.dart`
- [x] T012 [P] Tạo domain models & enums `SyncPhase` (`idle`, `syncing`, `synced`, `offline`, `error`, `unconfigured`), `SyncStateSnapshot` (`phase`, `pendingCount >= 0`, `conflictCount >= 0`, `lastSyncedAt`, `errorMessage`, `isRealtimeConnected`), `SyncBatchOutcome`, `SyncConflictResolution` (`remoteWins`, `localWins`, `markedConflict`), `SyncPullStats` (`pulledCount`, `appliedCount`, `conflictCount`, `maxServerUpdatedAt`) trong `lib/features/sync/domain/sync_models.dart` và interface `SyncRepository` trong `lib/features/sync/domain/sync_repository.dart`
- [x] T013 [P] Bổ sung các route constants `AppRoutes.splash` (`/splash`), `AppRoutes.auth` (`/auth`), `AppRoutes.forgotPassword` (`/auth/forgot-password`), `AppRoutes.verifyEmail` (`/auth/verify-email`), `AppRoutes.resetPassword` (`/auth/reset-password`) cùng helper `authPath`, `forgotPasswordPath`, `verifyEmailPath` trong `lib/core/router/routes.dart`
- [x] T014 [P] Tạo interfaces `AuthRepository` và `ProfileRepository` đúng hợp đồng `contracts/auth_sync_contracts.md` trong `lib/features/auth/domain/auth_repository.dart` (phụ thuộc T010)
- [x] T015 [P] Cập nhật `lib/main.dart` chỉ gọi `Supabase.initialize(...)` trong `try/catch` có timeout khởi tạo ngắn khi `AppConfig.isSupabaseConfigured == true`, ghi nhận trạng thái sẵn sàng của Supabase và đảm bảo không chặn `runApp` khi offline hoặc thiếu `.env` (phụ thuộc T007)
- [x] T016 [P] Viết unit test cho `SyncTableMapper` (serialize/deserialize UTC ISO-8601, `budgets.start_month` `'YYYY-MM-DD'`, `budgets.alert_thresholds` JSONB `List<dynamic>` & `String`, `recurring_rules.interval`, `profiles`, bỏ qua `categories.is_default == true`) trong `test/features/sync/sync_table_mapper_test.dart` (phụ thuộc T009)
- [x] T017 Tạo `SyncDao` (`claimGuestData`, `countPendingChanges`, `watchPendingCount`, `countConflictChanges`, `getPendingRowsForTable`, `applyPulledRows` trả `SyncPullStats` kèm `maxServerUpdatedAt` + LWW so sánh UTC `updated_at` + đánh dấu `conflict` ở mức từng dòng khi lỗi FK hoặc khi cha bị xóa mềm `deleted_at != null` trong khi con đang active `deleted_at == null`, `markRowsSynced`, `markRowConflict`, `clearUserData` xóa cứng 11 bảng con → cha trong 1 transaction giữ nguyên 11 danh mục `is_default = true` + xóa key `auth_session_mode`, `auth_cached_session`, `sync_last_synced_at`, `sync_last_error`, `last_*` trong `app_settings` nhưng giữ nguyên `theme_mode`, `pin_hash`, `biometric_enabled`, `reminder_*`) trong `lib/core/database/daos/sync_dao.dart` (phụ thuộc T009)
- [x] T018 Đăng ký `ProfilesDao` và `SyncDao` vào `@DriftDatabase(daos: [...])` (GIỮ NGUYÊN `schemaVersion = 1`) trong `lib/core/database/app_database.dart` và chạy `dart run build_runner build --delete-conflicting-outputs` sinh lại `lib/core/database/app_database.g.dart`, `lib/core/database/daos/profiles_dao.g.dart`, `lib/core/database/daos/sync_dao.g.dart` (phụ thuộc T008, T017)
- [x] T019 Viết unit test cho `SyncDao` và `ProfilesDao` với `NativeDatabase.memory()` (kiểm chứng `claimGuestData` bỏ qua 11 danh mục mặc định, `countPendingChanges`/`watchPendingCount`, `applyPulledRows` trả đúng `maxServerUpdatedAt`, LWW remote thắng vs local thắng + đánh dấu `conflict` khi vi phạm FK hoặc cha soft-deleted vs con active, `ProfilesDao.upsertLocalProfile` với `epoch(0)` UTC bị cloud profile mới hơn ghi đè đúng LWW, `markRowsSynced`, `clearUserData` xóa sạch 11 bảng con → cha mà giữ nguyên 11 danh mục `is_default = true` + `theme_mode`/`pin_hash`/`biometric_enabled`/`reminder_*` và xóa `auth_*`/`sync_*`/`last_*`) trong `test/core/database/sync_dao_test.dart` (phụ thuộc T018)

**Checkpoint**: Nền tảng database, gateway, mapper, domain models và unit test lõi đã hoàn chỉnh.

---

## Phase 3: User Story 1 — Dùng thử ngay ở chế độ Guest (Priority: P1) 🎯 MVP

**Goal**: Cho phép người dùng mới chọn `"Dùng thử không cần tài khoản"` ngay khi mở app (kể cả khi ngoại tuyến hoặc thiếu `.env`), ghi nhớ phiên Guest qua các lần khởi động lại để vào thẳng `/`, và hiển thị trạng thái Guest kèm nút Đăng nhập / Đăng ký trong Cài đặt.

**Independent Test**: Khởi chạy app khi chưa có phiên trước đó và đang tắt mạng, xác nhận màn `/auth` có đủ 4 lựa chọn, bấm `"Dùng thử không cần tài khoản"` để vào `/` với 11 danh mục mặc định, khởi động lại app để xác nhận vào thẳng `/`, và kiểm tra thẻ Guest trong Cài đặt (`"Dữ liệu chỉ lưu trên thiết bị này"`).

- [x] T020 [US1] Triển khai `loadInitialSession()`, `watchSession()`, lưu/đọc cache `app_settings` (`auth_session_mode`, `auth_cached_session`) và `enterGuestMode()` trong `lib/features/auth/data/supabase_auth_repository.dart` (phụ thuộc T007, T011, T014, T018)
- [x] T021 [US1] Tạo `authRepositoryProvider`, `authSessionProvider` (`NotifierProvider<AuthSessionController, AuthSession>`) và `currentUserIdProvider` (`Provider<String?>`) trong `lib/features/auth/presentation/providers/auth_providers.dart` (phụ thuộc T020; `userProfileProvider` được đăng ký ở T031 cùng `profileRepositoryProvider`)
- [x] T022 [P] [US1] Tạo `SplashScreen` hiển thị logo và trạng thái chờ khởi tạo ngắn (hỗ trợ Light/Dark, dùng token `design-system/spendwise/MASTER.md`) trong `lib/features/auth/presentation/screens/splash_screen.dart`
- [x] T023 [P] [US1] Tạo khung `AuthScreen` chào mừng/xác thực với đủ 4 lựa chọn (`Đăng nhập`, `Đăng ký`, `Tiếp tục với Google`, `"Dùng thử không cần tài khoản"` hoạt động ngay cả khi offline/thiếu `.env`; bố cục responsive Mobile/Web, Light/Dark, dùng `AppButton`/`AppCard`/`Theme`) trong `lib/features/auth/presentation/screens/auth_screen.dart` (phụ thuộc T021)
- [x] T024 [US1] Cập nhật `lib/core/router/app_router.dart` bổ sung `_AuthRouterRefreshNotifier` (`ChangeNotifier` gắn `refreshListenable` của `GoRouter`, không tạo lại `GoRouter`), đăng ký `/splash` và `/auth`, và thêm redirect guard (`initializing -> /splash`, `unauthenticated -> /auth` trừ `/auth/*`, `guest -> /` và cho phép `/auth?mode=upgrade`, `/auth/forgot-password`, `/auth/verify-email`, `authenticated` khi `isPasswordRecovery == true` thì ép/giữ tại `/auth/reset-password` thay vì đẩy về `/`, ngược lại `authenticated -> /`) (phụ thuộc T013, T021, T022, T023)
- [x] T025 [US1] Tạo `AccountSyncCard` (trạng thái Guest hiển thị rõ `"Dữ liệu chỉ lưu trên thiết bị này"` kèm nút `Đăng nhập / Đăng ký` điều hướng `/auth?mode=upgrade`, kèm khung cho trạng thái đã đăng nhập) trong `lib/features/auth/presentation/widgets/account_sync_card.dart`, và tích hợp thay phần placeholder Tài khoản trong `lib/features/settings/presentation/screens/settings_screen.dart` (phụ thuộc T021, T024)
- [x] T026 [US1] Cập nhật `test/widget_test.dart` override `authSessionProvider` sang trạng thái Guest và bảo đảm `SyncController`/`AccountSyncCard` short-circuit khi `status != authenticated` để `widget_test.dart` giữ cách ly 100% (không chạm SQLite/Drift hay `connectivity_plus`) và toàn bộ test 5 tab & Widget Gallery hiện có luôn pass với router guard mới (phụ thuộc T024)
- [x] T027 [P] [US1] Viết unit test khởi động offline & chế độ Guest (`loadInitialSession`, `enterGuestMode`, ghi nhớ phiên Guest qua restart không cần mạng) trong `test/features/auth/auth_repository_test.dart` (phụ thuộc T020)

**Checkpoint**: MVP Guest Mode hoạt động độc lập, giữ phiên qua khởi động lại và giữ nguyên 100% test cũ.

---

## Phase 4: User Story 2 — Đăng ký và Đăng nhập bằng Email/Password (Priority: P1)

**Goal**: Hỗ trợ đầy đủ đăng ký, đăng nhập Email/Mật khẩu kèm validate trực tiếp bằng tiếng Việt, màn hình chờ xác minh email (+ gửi lại), luồng Quên mật khẩu & Đặt lại mật khẩu, và duy trì phiên ngoại tuyến.

**Independent Test**: Kiểm tra validation nhập sai email/mật khẩu `< 8` ký tự/không khớp, đăng ký thành công ở cả 2 chế độ (xác minh email vs vào thẳng + tạo profile mặc định), đăng nhập sai/đúng, khởi động lại app khi offline vẫn giữ phiên `authenticated`, và hoàn tất luồng Quên mật khẩu.

- [x] T028 [P] [US2] Tạo `AuthValidators` thực thi quy tắc từ `data-model.md`: `email` (trim, không rỗng, khớp `^[^@\s]+@[^@\s]+\.[^@\s]+$`), `password` (không rỗng, `8..72` ký tự), `confirmPassword` (khớp chính xác `password`), `displayName` (optional lúc đăng ký; khi nhập thì trim, `1..50` ký tự; fallback theo thứ tự: tên Google OAuth → phần trước `@` của email → `"Người dùng SpendWise"`) trong `lib/features/auth/domain/auth_validators.dart`
- [x] T029 [P] [US2] Viết unit test cho `AuthValidators` (email hợp lệ/sai/khoảng trắng, mật khẩu `< 8` / `8..72` / `> 72`, xác nhận khớp/lệch, `displayName` trim/`> 50` ký tự và quy tắc fallback) trong `test/features/auth/auth_validators_test.dart` (phụ thuộc T028)
- [x] T030 [P] [US2] Viết unit test cho `AuthErrorMapper` (sai thông tin, email chưa xác minh, email đã tồn tại, link hết hạn, timeout, mất mạng, thiếu `.env` — xác nhận thông báo tiếng Việt thân thiện, không lộ raw exception) trong `test/features/auth/auth_error_mapper_test.dart` (phụ thuộc T011)
- [x] T031 [US2] Triển khai `DriftProfileRepository` (`watchProfile`, `ensureProfile` nhận `bool isExplicitUserInput = false`: khi local chưa có và `isExplicitUserInput == false` thì seed `updatedAt = epoch(0)` UTC để cloud profile thắng LWW khi Pull và `isExplicitUserInput == true` mới dùng `nowUtc`, `currency = 'VND'`, `locale = 'vi_VN'`, `updateDisplayName`) trong `lib/features/auth/data/drift_profile_repository.dart` và đăng ký cả `profileRepositoryProvider` lẫn `userProfileProvider` (`StreamProvider<UserProfileModel?>`) trong `lib/features/auth/presentation/providers/auth_providers.dart` (phụ thuộc T014, T018, T021)
- [x] T032 [US2] Hoàn thiện `signInWithEmail`, `signUpWithEmail` (hỗ trợ cả 2 nhánh: yêu cầu xác minh email vs vào thẳng kèm gọi `ensureProfile(..., isExplicitUserInput: displayName?.trim().isNotEmpty == true)` lúc đăng ký và `isExplicitUserInput: false` lúc đăng nhập + lưu `auth_cached_session`), `resendVerificationEmail`, `sendPasswordResetEmail`, `updatePassword`, và xử lý sự kiện `onAuthStateChange` (`passwordRecovery` đặt `isPasswordRecovery = true` và reset `false` sau `updatePassword()`; xử lý `AuthChangeSnapshot.errorCode` như `otp_expired`/`access_denied` khi link xác minh/đặt lại mật khẩu hết hạn) trong `lib/features/auth/data/supabase_auth_repository.dart` và `lib/features/auth/presentation/providers/auth_providers.dart` (phụ thuộc T020, T028, T031)
- [x] T033 [US2] Hoàn thiện biểu mẫu Đăng nhập & Đăng ký Email/Mật khẩu trong `lib/features/auth/presentation/screens/auth_screen.dart` (validate ngay tại từng trường bằng `AuthValidators`, bật/tắt ẩn hiện mật khẩu, nút chuyển loading chống bấm lặp, thông báo lỗi tiếng Việt, link `"Quên mật khẩu"`, hiển thị trạng thái tạm không khả dụng khi thiếu `.env` mà vẫn cho dùng Guest) (phụ thuộc T023, T028, T032)
- [x] T034 [P] [US2] Tạo `ForgotPasswordScreen` (nhập email hợp lệ, gửi hướng dẫn đặt lại mật khẩu, hiển thị xác nhận rõ ràng hoặc nhận lỗi deep link hết hạn `error_code=otp_expired` để hiển thị thông báo tiếng Việt thân thiện kèm nút gửi lại; Light/Dark & Mobile/Web) trong `lib/features/auth/presentation/screens/forgot_password_screen.dart` (phụ thuộc T028, T032)
- [x] T035 [P] [US2] Tạo `VerifyEmailScreen` (hiển thị email chờ xác minh, hướng dẫn kiểm tra hộp thư, nút `"Gửi lại email xác minh"` có cooldown `60 giây` đếm ngược chống gửi lặp, xử lý link hết hạn kèm gửi lại, nút quay lại Đăng nhập) trong `lib/features/auth/presentation/screens/verify_email_screen.dart` (phụ thuộc T032)
- [x] T036 [P] [US2] Tạo `ResetPasswordScreen` (nhập mật khẩu mới `8..72` ký tự + xác nhận mật khẩu khi mở liên kết khôi phục, xử lý lỗi deep link hết hạn `otp_expired` từ callback URI / `onAuthStateChange` kèm tùy chọn yêu cầu gửi lại email) trong `lib/features/auth/presentation/screens/reset_password_screen.dart` (phụ thuộc T028, T032)
- [x] T037 [US2] Đăng ký routes `/auth/forgot-password`, `/auth/verify-email`, `/auth/reset-password`, giữ tuyến `/auth/reset-password` khi `AuthSession.isPasswordRecovery == true`, chuyển hướng sự kiện `passwordRecovery` sang `/auth/reset-password`, và chuyển lỗi deep link hết hạn (`otp_expired`) về màn hình hướng dẫn gửi lại trong `lib/core/router/app_router.dart` (phụ thuộc T024, T034, T035, T036)
- [x] T038 [P] [US2] Bổ sung unit test cho `signInWithEmail`, `signUpWithEmail` (cả 2 nhánh có/không xác minh email), giữ phiên `authenticated` khi mở lại offline, `sendPasswordResetEmail` và `updatePassword` vào `test/features/auth/auth_repository_test.dart` (phụ thuộc T032)

**Checkpoint**: Luồng xác thực Email/Mật khẩu, xác minh email và khôi phục mật khẩu hoàn tất trên mọi màn hình.

---

## Phase 5: User Story 3 — Đăng nhập nhanh bằng tài khoản Google (Google OAuth) (Priority: P1)

**Goal**: Cho phép đăng nhập/đăng ký 1 chạm qua Google OAuth (PKCE) trên cả Android và Web, tự tạo hồ sơ mặc định từ thông tin Google, và xử lý sạch khi người dùng hủy hoặc trình duyệt chặn popup mà không treo loading.

**Independent Test**: Nhấn `"Tiếp tục với Google"` trên Android và Web để xác nhận đăng nhập + tạo `profiles`; bấm Hủy / đóng Custom Tabs giữa chừng hoặc giả lập mất mạng để kiểm chứng trạng thái loading tắt ngay sau grace window và trả về thông báo tiếng Việt thân thiện.

- [x] T039 [US3] Triển khai `startGoogleOAuth()` dùng `AuthFlowType.pkce` (toàn bộ `kIsWeb`/`Uri.base.origin`/`LaunchMode` đóng gói hoàn toàn trong `lib/core/supabase/supabase_gateway.dart`, không import trong `lib/features/auth/`), tự gọi `ensureProfile(..., isExplicitUserInput: false)` với tên hiển thị từ Google (hoặc fallback `epoch(0)` UTC để không đè `displayName` cloud của tài khoản Google đã có), và xử lý lỗi hủy/từ chối/chặn popup/mất mạng trong `lib/core/supabase/supabase_gateway.dart` và `lib/features/auth/data/supabase_auth_repository.dart` (phụ thuộc T003, T007, T032)
- [x] T040 [US3] Bổ sung cờ `isOAuthInProgress` và `WidgetsBindingObserver` (`didChangeAppLifecycleState(AppLifecycleState.resumed)` kèm cửa sổ ân hạn `1500ms`) trong `lib/features/auth/presentation/providers/auth_providers.dart` và nối vào nút `"Tiếp tục với Google"` trên `lib/features/auth/presentation/screens/auth_screen.dart` để tắt loading sạch và hiện `"Bạn đã hủy đăng nhập bằng Google."` khi người dùng đóng Custom Tabs giữa chừng (phụ thuộc T033, T039)
- [x] T041 [P] [US3] Bổ sung unit test cho Google OAuth (tài khoản Google mới tự tạo hồ sơ, tài khoản Google cũ, hủy/từ chối/mất mạng/thiếu `.env` giải phóng trạng thái loading sạch) vào `test/features/auth/auth_repository_test.dart` (phụ thuộc T039, T040)
- [x] T042 [P] [US3] Viết widget test cho `AuthScreen` (4 lựa chọn đầy đủ, validation tiếng Việt Email/Password, ẩn/hiện mật khẩu, fallback thiếu `.env` vẫn bấm Guest được, nút Google xử lý hủy không kẹt loading, kiểm thử cả Light/Dark mode và Mobile `< 600dp` / Web `> 1024dp`) trong `test/features/auth/auth_screen_test.dart` (phụ thuộc T033, T040)

**Checkpoint**: Google OAuth hoạt động an toàn trên Android & Web với lifecycle cancel guard hoàn chỉnh.

---

## Phase 6: User Story 4 — Nâng cấp từ Guest lên tài khoản và hợp nhất dữ liệu (Priority: P2)

**Goal**: Cho phép người dùng đang ở chế độ Guest chuyển sang Đăng nhập hoặc Đăng ký mà giữ nguyên 100% dữ liệu cá nhân cục bộ (gắn `user_id` mới, đánh dấu `pending`), giữ nguyên 11 danh mục mặc định dùng chung, và tương thích ngược hoàn toàn với các repository của `010` và `011`.

**Independent Test**: Tạo ví, danh mục tùy chỉnh và giao dịch ở chế độ Guest; từ Cài đặt nâng cấp lên tài khoản mới và tài khoản đã có dữ liệu trên cloud; kiểm tra dữ liệu Guest được gắn `user_id`, giữ trạng thái `pending` nếu mất mạng, không nhân bản 11 danh mục mặc định, và toàn bộ 68 test cũ của `010`/`011` vẫn pass.

- [x] T043 [US4] Hoàn thiện luồng nâng cấp Guest (`?mode=upgrade`) trên `lib/features/auth/presentation/screens/auth_screen.dart` và `lib/features/auth/data/supabase_auth_repository.dart`: khi đăng nhập/đăng ký (Email hoặc Google) thành công từ Guest, gọi `SyncDao.claimGuestData(userId)` + `ProfileRepository.ensureProfile(..., isExplicitUserInput: ...)` (chỉ truyền `true` khi đăng ký mới có nhập `displayName`, truyền `false` khi đăng nhập tài khoản cũ) trong transaction cục bộ, giữ nguyên 11 danh mục `is_default = true`, giữ bản ghi `pending` an toàn nếu mất mạng ngay khi đồng bộ (phụ thuộc T018, T032, T039)
- [x] T044 [P] [US4] Thêm tham số tùy chọn `String? Function()? currentUserIdGetter` (mặc định `null` giữ tương thích ngược 100% với unit test cũ) vào `DriftWalletRepository` trong `lib/features/wallets/data/drift_wallet_repository.dart` và tiêm `currentUserIdGetter: () => ref.read(currentUserIdProvider)` trong `lib/features/wallets/presentation/providers/wallet_providers.dart` (phụ thuộc T021)
- [x] T045 [P] [US4] Thêm tham số tùy chọn `String? Function()? currentUserIdGetter` (mặc định `null`) vào `DriftCategoryRepository` trong `lib/features/categories/data/drift_category_repository.dart` và tiêm `currentUserIdGetter: () => ref.read(currentUserIdProvider)` trong `lib/features/categories/presentation/providers/category_providers.dart` (chỉ gắn `userId` cho danh mục tùy chỉnh `isDefault = false`) (phụ thuộc T021)
- [x] T046 [P] [US4] Thêm tham số tùy chọn `String? Function()? currentUserIdGetter` (mặc định `null`) vào `DriftTransactionRepository` trong `lib/features/transactions/data/drift_transaction_repository.dart` và tiêm `currentUserIdGetter: () => ref.read(currentUserIdProvider)` trong `lib/features/transactions/presentation/providers/transaction_providers.dart` (phụ thuộc T021)
- [x] T047 [P] [US4] Bổ sung unit test luồng nâng cấp Guest → tài khoản mới và Guest → tài khoản có sẵn dữ liệu cloud (gồm trường hợp mất mạng ngay khi đồng bộ, kiểm chứng 0 danh mục mặc định trùng lặp) vào `test/features/auth/auth_repository_test.dart` (phụ thuộc T043)

**Checkpoint**: Nâng cấp từ Guest bảo toàn toàn vẹn dữ liệu và tích hợp sạch `010`/`011`.

---

## Phase 7: User Story 5 — Đồng bộ dữ liệu đám mây hai chiều & thời gian thực giữa nhiều thiết bị (Priority: P2)

**Goal**: Triển khai động cơ đồng bộ 2 chiều **Claim → Pull-First LWW → Push 11 bảng theo thứ tự cha → con → Reconcile Server Timestamp**, lắng nghe Supabase Realtime (`300ms` debounce), tự đẩy thay đổi mới từ Drift (`800ms` debounce), kích hoạt sync khi đăng nhập/có mạng lại/resume app/bấm thủ công, và hiển thị trạng thái minh bạch trong Cài đặt.

**Independent Test**: Mock `SupabaseGateway` & `NetworkStatusService` kết hợp Drift in-memory để kiểm chứng: Pull-First LWW không bị trigger server ghi đè bản mới hơn, Push đủ 11 bảng theo thứ tự cha → con, đồng bộ xóa mềm `deleted_at`, tự đồng bộ khi có mạng lại, đánh dấu `conflict` ở mức bản ghi khi lỗi FK, và kiểm tra widget hiển thị đủ trạng thái sync trên `AccountSyncCard`.

- [x] T048 [US5] Triển khai `SupabaseSyncRepository` (`watchPendingCount`, `getPendingCount`, `getLastSyncedAt`, `getLastSyncError`, `syncAll`) thực thi chu trình **Claim (`claimGuestData`) → Pull-First + Local LWW (`pullTableUpdatedAfter` dùng `watermark - 5s` với `>=` + `applyPulledRows` kiểm tra soft-delete cha-con) → Push 11 bảng theo thứ tự cha → con (`getPendingRowsForTable` + `upsertTableRows` có `.select()` + `markRowsSynced`)**, bọc `RetryPolicy` (`20s` timeout, retry `1s -> 2s -> 4s`), đánh dấu `SyncStatus.conflict` ở mức bản ghi khi lỗi constraint/FK, và cập nhật `sync_last_synced_at` từ `max(maxPulledServerUpdatedAt, maxPushedServerUpdatedAt)` (giữ watermark cũ hoặc `nowUtc - 5s` nếu 0 dòng thay đổi) cùng `sync_last_error` trong `app_settings` tại `lib/features/sync/data/supabase_sync_repository.dart` (phụ thuộc T004, T006, T007, T009, T012, T018)
- [x] T049 [US5] Tạo `networkStatusServiceProvider`, `isOnlineProvider`, `pendingSyncCountProvider`, `syncRepositoryProvider`, và `syncControllerProvider` (`NotifierProvider<SyncController, SyncStateSnapshot>`) trong `lib/features/sync/presentation/providers/sync_providers.dart`: phụ thuộc 1 chiều vào `authSessionProvider` (khi `status != authenticated` thì short-circuit hoàn toàn không mở DB/`connectivity_plus`, và dùng `ref.listen(authSessionProvider, ...)` tự đóng Realtime channel + hủy timer ngay khi rời `authenticated`), quản lý khóa mutex chống sync chồng chéo (xếp hàng gộp lượt kế tiếp), mở 1 kênh Realtime `spendwise-sync-$userId` (`debounce 300ms` → incremental `pullOnly`), theo dõi `watchPendingCount` (`debounce 800ms` → auto-push khi online & authenticated), tự đồng bộ tại 4 điểm (sau đăng nhập/nâng cấp, khi `isOnlineProvider` `false -> true`, khi `AppLifecycleState.resumed`, khi bấm `syncNow()`) (phụ thuộc T006, T021, T048)
- [x] T050 [US5] Kết nối `WidgetsBindingObserver` (`AppLifecycleState.resumed`) và kích hoạt `syncControllerProvider` ở cấp root trong `lib/app.dart` (chỉ kích hoạt tác vụ resume sync khi `authSession.status == AuthStatus.authenticated` để không chạm DB/`connectivity_plus` ở chế độ Guest/`widget_test.dart`) (phụ thuộc T049)
- [x] T051 [US5] Mở rộng `AccountSyncCard` trong `lib/features/auth/presentation/widgets/account_sync_card.dart` short-circuit sạch ở trạng thái Guest (không chạm DB/network của `syncControllerProvider`), hiển thị minh bạch đầy đủ trạng thái đồng bộ: `Đã đồng bộ` (kèm mốc thời gian gần nhất), `Đang đồng bộ`, `Ngoại tuyến / Đang chờ đồng bộ` (kèm số lượng `pendingCount`), `Lỗi đồng bộ` (kèm thông báo tiếng Việt thân thiện + nút `"Đồng bộ ngay"`), `Chưa cấu hình` khi thiếu `.env`, và hiển thị chỉ báo nhẹ khi `conflictCount > 0` kèm nút `"Đồng bộ ngay"` (phụ thuộc T025, T049)
- [x] T052 [P] [US5] Viết unit test toàn diện cho `SupabaseSyncRepository` và `SyncController` (mock `SupabaseGateway` & `NetworkStatusService` + `NativeDatabase.memory()`): Pull-First LWW tránh trigger server đè bản mới hơn, clock skew (đồng hồ máy khách chạy nhanh hơn server không bỏ sót bản ghi nhờ server-timestamp watermark + `5s` overlap `>=`), đăng nhập thiết bị mới không đè cloud `display_name` nhờ `epoch(0)` UTC fallback, xung đột cha soft-deleted vs con active đánh dấu `conflict` an toàn, đẩy 11 bảng đúng thứ tự cha → con, lan truyền xóa mềm `deleted_at`, hợp nhất Guest + cloud, và offline/timeout/retry trong `test/features/sync/supabase_sync_repository_test.dart` (phụ thuộc T048, T049)
- [x] T053 [P] [US5] Bổ sung widget test cho `AccountSyncCard` kiểm tra hiển thị các trạng thái (`Guest`, `Đã đồng bộ`, `Đang đồng bộ`, `Ngoại tuyến + số mục chờ`, `Lỗi đồng bộ + nút Đồng bộ ngay`, và chỉ báo `conflictCount > 0`) vào `test/features/auth/auth_screen_test.dart` (phụ thuộc T051)

**Checkpoint**: Đồng bộ hai chiều 11 bảng, Realtime, auto-sync và UI trạng thái đồng bộ đã sẵn sàng.

---

## Phase 8: User Story 6 — Quản lý hồ sơ cá nhân và Đăng xuất an toàn (Priority: P3)

**Goal**: Cho phép xem thông tin tài khoản, chỉnh sửa tên hiển thị (đồng bộ sang thiết bị khác) và thực hiện đăng xuất an toàn (cảnh báo 3 lựa chọn khi còn `pendingCount > 0`, dọn sạch 11 bảng cá nhân con → cha trong khi giữ nguyên 11 danh mục mặc định và tùy chọn cục bộ của thiết bị).

**Independent Test**: Đổi tên hiển thị trong Cài đặt và xác nhận `profiles.sync_status = pending`; thử đăng xuất khi `pendingCount > 0` để xác nhận dialog 3 nút; hoàn tất đăng xuất và xác nhận dữ liệu tài khoản A bị xóa sạch, 11 danh mục mặc định + `theme_mode` còn nguyên, đăng nhập tài khoản B thấy 0 bản ghi của A.

- [x] T054 [US6] Tách sạch phụ thuộc đăng xuất (khử circular dependency): `AuthRepository.signOut()` chỉ gọi `SupabaseGateway.signOut()` (trong `try/catch`) + `SyncDao.clearUserData()` dọn sạch 11 bảng con → cha và đưa phiên về `AuthStatus.unauthenticated` (`isPasswordRecovery = false`); `AuthSessionController.signOut({SignOutChoice choice = SignOutChoice.discardAndSignOut, Future<Result<void>> Function()? onSyncBeforeSignOut})` điều phối 3 nhánh `SignOutChoice` (`syncAndSignOut` chạy callback `onSyncBeforeSignOut` — nếu thất bại thì dừng đăng xuất và báo lỗi; `cancel` ở lại phiên; `discardAndSignOut` gọi `AuthRepository.signOut()`), trong khi `SyncController` tự đóng Realtime channel reactive khi `authSessionProvider` rời `authenticated` trong `lib/features/auth/data/supabase_auth_repository.dart` và `lib/features/auth/presentation/providers/auth_providers.dart` (phụ thuộc T018, T021; không phụ thuộc ngược T049)
- [x] T055 [US6] Triển khai phần hiển thị thông tin tài khoản (`displayName`, `email`, `provider`, `currency`) và hộp thoại chỉnh sửa tên hiển thị (validate `1..50` ký tự bằng `AuthValidators`, lưu ngay qua `ProfileRepository.updateDisplayName` và đồng bộ lên đám mây) trong `lib/features/auth/presentation/widgets/account_sync_card.dart` (phụ thuộc T028, T031, T051)
- [x] T056 [US6] Triển khai luồng nút `"Đăng xuất"` trong `lib/features/auth/presentation/widgets/account_sync_card.dart`: kiểm tra `pendingCount`; nếu `== 0` mở `AppDialog` xác nhận đăng xuất; nếu `> 0` mở `AppDialog` cảnh báo nêu rõ số lượng thay đổi chưa đồng bộ với đúng 3 lựa chọn (`"Đồng bộ ngay rồi đăng xuất"`, `"Hủy"`, `"Đăng xuất và bỏ thay đổi chưa đồng bộ"`) và truyền `onSyncBeforeSignOut: () => ref.read(syncControllerProvider.notifier).syncNow()` khi chọn `SignOutChoice.syncAndSignOut` (phụ thuộc T054, T055)
- [x] T057 [P] [US6] Bổ sung unit test chỉnh sửa hồ sơ (`updateDisplayName` validate `1..50` ký tự + đánh dấu `pending`) và đăng xuất an toàn khớp hợp đồng đã tách (`AuthRepository.signOut()` và `AuthSessionController.signOut(choice: ..., onSyncBeforeSignOut: ...)` cho 3 nhánh `SignOutChoice`, xóa 100% dữ liệu cá nhân, giữ 11 danh mục mặc định & `theme_mode`, đổi sang tài khoản B thấy 0 bản ghi tài khoản A) vào `test/features/auth/auth_repository_test.dart` (phụ thuộc T054, T055)
- [x] T058 [P] [US6] Bổ sung widget test chỉnh sửa tên hiển thị và hộp thoại cảnh báo Đăng xuất 3 lựa chọn khi `pendingCount > 0` vào `test/features/auth/auth_screen_test.dart` (phụ thuộc T055, T056)

**Checkpoint**: Vòng đời tài khoản khép kín từ tạo mới/Guest đến chỉnh sửa hồ sơ và đăng xuất sạch dữ liệu.

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: Rà soát chất lượng mã nguồn theo `constitution.md` & `MASTER.md`, chạy kiểm chứng tự động đa nền tảng, cập nhật tiến độ nhóm và kiểm thử thủ công E2E.

- [x] T059 Rà soát toàn bộ tệp mới/sửa trong `lib/core/supabase/`, `lib/core/platform/`, `lib/core/database/daos/`, `lib/core/router/`, `lib/features/auth/`, `lib/features/sync/`, `lib/features/settings/`: đảm bảo 0 màu/fontSize/spacing hardcode (tuân thủ `design-system/spendwise/MASTER.md`), 0 `print()`, 0 `TODO` treo, 0 unused imports, 0 key/secret hardcode
- [x] T060 Chạy đầy đủ lệnh kiểm chứng tự động đối chiếu `pubspec.yaml`, `analysis_options.yaml`, `lib/`, `test/`: kiểm tra hợp lệ XML `android/app/src/main/AndroidManifest.xml`, `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze` (sạch 0 lỗi), `flutter test` (100% pass gồm toàn bộ test cũ `010`/`011` và toàn bộ test mới `001`), `flutter build web` (thành công), và `flutter build apk --debug` (nếu máy có sẵn Android SDK)
- [x] T061 Cập nhật trạng thái tiến độ module `001-auth-cloud-sync` trong `PROGRESS.md` sau khi hoàn thành triển khai/kiểm chứng
- [ ] T062 Kiểm thử thủ công E2E theo 8 kịch bản trong `specs/001-auth-cloud-sync/quickstart.md` trên **Chrome (Web)** và **Android** (Guest offline, Email/Password & Quên mật khẩu, Google OAuth & Hủy, Nâng cấp Guest + Hợp nhất, Realtime 2 thiết bị `< 5s`, Offline + Reconnect + LWW `< 15s`, Đổi tên & Đăng xuất 3 lựa chọn, Fallback thiếu `.env`, Light/Dark & Responsive) *(Đã pass live trên Web + Supabase Cloud `xpbbhzztiawizgjlaktj`: US1 Guest/IndexedDB + Light/Dark + Responsive, US2 Email Sign-Up/Sign-In, US4 nâng cấp Guest & hợp nhất 0 trùng 11 danh mục mặc định, US5 Realtime Web ↔ Supabase Cloud `< 5s` không reload cho update tx / insert & soft-delete ví, US6 đổi tên hiển thị + đăng xuất sạch + cách ly tài khoản A↔B + kéo lại cloud; 0 console errors. Chưa test live: Google OAuth US3 do chưa bật Google provider trên Supabase, Quên mật khẩu gửi mail thật, Android APK cross-device US5 do không có thiết bị/emulator, và giả lập offline LWW / hộp thoại đăng xuất 3 lựa chọn khi mất mạng do sandbox trình duyệt không hỗ trợ — đã cover bằng unit/widget test tự động)*

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: Bắt đầu ngay (`T001`–`T004` làm song song được sau/cùng lúc cài package; `T005` sau `T004`).
- **Phase 2 (Foundational)**: Phụ thuộc hoàn tất Phase 1 — **CHẶN** toàn bộ User Story (`T018` chạy `build_runner` sau `T008` và `T017`).
- **Phase 3 (US1 — Guest Mode, P1 🎯 MVP)**: Phụ thuộc Phase 2 (`T020` → `T021` → `T024`/`T025`/`T026`).
- **Phase 4 (US2 — Email/Password, P1)**: Phụ thuộc Phase 2 và kế thừa `supabase_auth_repository.dart`/`auth_screen.dart` từ US1 (`T028`–`T030` làm song song ngay sau Phase 2).
- **Phase 5 (US3 — Google OAuth, P1)**: Phụ thuộc `T003`, `T007` và nền AuthRepository/AuthScreen của US2 (`T032`, `T033`).
- **Phase 6 (US4 — Guest Upgrade, P2)**: Phụ thuộc US1–US3 (`T032`, `T039`); các task `T044`–`T046` tích hợp `010`/`011` chỉ phụ thuộc `currentUserIdProvider` (`T021`) nên có thể làm song song.
- **Phase 7 (US5 — Bidirectional & Realtime Sync, P2)**: Phụ thuộc Phase 2 (`T004`, `T006`, `T007`, `T009`, `T012`, `T018`) và `T021`/`T025`; có thể triển khai song song phần repository (`T048`) ngay khi US1 xong `auth_providers.dart`.
- **Phase 8 (US6 — Profile & Safe Sign-Out, P3)**: Phụ thuộc `T028`, `T031`, `T048`, `T049`, `T051`.
- **Phase 9 (Polish)**: Thực hiện sau khi hoàn tất toàn bộ US1–US6.

### User Story Dependencies

- **US1 (P1)**: Độc lập sau Phase 2 — là nền tảng điều hướng và Guest session.
- **US2 (P1)**: Tiếp nối US1 để hoàn thiện `SupabaseAuthRepository` và `AuthScreen`.
- **US3 (P1)**: Tiếp nối US2 để thêm luồng PKCE Google OAuth + lifecycle cancel guard.
- **US4 (P2)**: Kế thừa US1–US3 và mở rộng nhẹ cho `010`/`011`.
- **US5 (P2)**: Độc lập về engine sync (`lib/features/sync/`), chỉ cần `currentUserIdProvider` và `AccountSyncCard`.
- **US6 (P3)**: Tổng hợp `ProfileRepository` (US2) + `SyncRepository` (US5) + `AccountSyncCard` (US1/US5).

### Parallel Opportunities

- **Phase 1**: `T002`, `T003`, `T004` song song.
- **Phase 2**: `T006`–`T015` (tất cả trừ `T017`/`T018`/`T019`) song song trên các tệp tách biệt; `T016` chạy ngay sau `T009`.
- **US1 & US2**: `T022`, `T023`, `T027`, `T028`–`T030`, `T034`–`T036` song song được theo nhóm tệp khác nhau.
- **US4**: `T044` (`wallets`), `T045` (`categories`), `T046` (`transactions`) song song hoàn toàn.
- **US5 & US6 tests**: `T052`, `T053`, `T057`, `T058` song song với/ngay sau phần implementation tương ứng.

---

## Parallel Examples

```text
# Nhóm Foundational chạy song song ngay sau Setup (Phase 2):
Task T006: lib/core/platform/network_status_service.dart (+ platform_services.dart)
Task T007: lib/core/supabase/supabase_gateway.dart
Task T008: lib/core/database/daos/profiles_dao.dart
Task T009: lib/features/sync/data/sync_table_mapper.dart
Task T010: lib/features/auth/domain/auth_models.dart
Task T011: lib/features/auth/data/auth_error_mapper.dart
Task T012: lib/features/sync/domain/sync_models.dart + sync_repository.dart
Task T013: lib/core/router/routes.dart

# Nhóm màn hình phụ & unit test của US2 chạy song song:
Task T029: test/features/auth/auth_validators_test.dart
Task T030: test/features/auth/auth_error_mapper_test.dart
Task T034: lib/features/auth/presentation/screens/forgot_password_screen.dart
Task T035: lib/features/auth/presentation/screens/verify_email_screen.dart
Task T036: lib/features/auth/presentation/screens/reset_password_screen.dart

# Nhóm tích hợp backward-compatible 010/011 trong US4 chạy song song:
Task T044: lib/features/wallets/data/drift_wallet_repository.dart + wallet_providers.dart
Task T045: lib/features/categories/data/drift_category_repository.dart + category_providers.dart
Task T046: lib/features/transactions/data/drift_transaction_repository.dart + transaction_providers.dart
```

---

## Implementation Strategy

### MVP First (User Story 1 Only — Phase 1 + 2 + 3)

1. Hoàn tất **Phase 1: Setup** (`T001`–`T005`).
2. Hoàn tất **Phase 2: Foundational** (`T006`–`T019`) — cổng bắt buộc cho mọi story.
3. Hoàn tất **Phase 3: US1 — Guest Mode** (`T020`–`T027`).
4. **Dừng kiểm chứng MVP**: `flutter analyze` sạch lỗi, `flutter test` (gồm `test/widget_test.dart` đã override Guest và 68 test `010`/`011`) pass 100%, mở app offline chọn Guest vào thẳng `/`.

### Incremental Delivery (Theo độ ưu tiên `P1 -> P2 -> P3`)

1. **Increment 1 (MVP Guest)**: Phase 1 + Phase 2 + Phase 3 (`T001`–`T027`) → dùng thử offline ngay.
2. **Increment 2 (Full Auth P1)**: Phase 4 (`US2` Email/Password) + Phase 5 (`US3` Google OAuth) → đăng nhập/đăng ký đa phương thức Android & Web.
3. **Increment 3 (Cloud Sync P2)**: Phase 6 (`US4` Guest Upgrade + `010`/`011`) + Phase 7 (`US5` Sync 2 chiều & Realtime) → đồng bộ đa thiết bị hoàn chỉnh.
4. **Increment 4 (Account Lifecycle P3 + Polish)**: Phase 8 (`US6` Profile & Safe Sign-Out) + Phase 9 (`T059`–`T062`) → hoàn thiện chuẩn PR merge vào `dev`.

---

## Notes

- Mọi task kiểm thử viết sát theo nghiệp vụ tài chính/sync để đáp ứng Hiến pháp Nguyên tắc VII (không để sót test lỗi Guest merge, LWW, FK order, OAuth cancel và Sign-Out cleanup).
- Giữ nguyên tham số tùy chọn `currentUserIdGetter` (default `null`) ở `010`/`011` để toàn bộ test hiện có không bị phá vỡ.
- Khuyến nghị commit theo từng nhóm logic tuân thủ Conventional Commits (`chore:`, `feat(auth):`, `feat(sync):`, `test:`, `docs:`).

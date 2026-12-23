# Implementation Plan: Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây

**Branch**: `feat/duong-auth-sync` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-auth-cloud-sync/spec.md`

## Summary

Triển khai phân hệ **Xác thực Tài khoản (Email/Mật khẩu + Google OAuth), Chế độ Guest kèm Hợp nhất Dữ liệu, Quản lý Hồ sơ và Đồng bộ Đám mây 2 chiều thời gian thực** (dải số `001` của Dương) trên nền tảng Android và Web theo mô hình offline-first. Thiết kế sử dụng `supabase_flutter` và `connectivity_plus` đóng gói phía sau các lớp trừu tượng (`SupabaseGateway`, `NetworkStatusService`) để đảm bảo hoạt động mượt khi ngoại tuyến, fallback an toàn khi chưa cấu hình `.env`, và kiểm thử đơn vị không phụ thuộc mạng. Chu trình đồng bộ áp dụng **Claim Orphaned → Pull-First LWW → Push theo thứ tự phụ thuộc FK 11 bảng → Reconcile Server Timestamp**, kết hợp Supabase Realtime (`20261223000002_enable_realtime.sql`) và tự động đẩy thay đổi cục bộ từ Drift sang Supabase.

## Technical Context

**Language/Version**: Dart `^3.14.0` / Flutter (Material 3, `material_ui: ^1.1.0`)

**Primary Dependencies**:
- Đã có: `flutter_riverpod`, `go_router`, `drift`, `drift_flutter`, `google_fonts`, `intl`, `equatable`
- **Cần thêm ở bước implement (Team Lead Dương chốt)**: `supabase_flutter` (Auth Email/Password, PKCE OAuth, PostgREST, Realtime), `connectivity_plus` (theo dõi trạng thái kết nối mạng trên Android & Web)
- **KHÔNG thêm package trùng chức năng**: Không dùng `google_sign_in`, không dùng thêm thư viện HTTP/storage/state khác.

**Storage**:
- Local: Drift (`AppDatabase`, `schemaVersion = 1` — không đổi phiên bản schema, bổ sung `ProfilesDao` và `SyncDao`), lưu snapshot phiên và cấu hình sync tối giản tại `app_settings`.
- Cloud: Supabase PostgreSQL (`20261220000001_initial_schema.sql` + migration cộng thêm `20261223000002_enable_realtime.sql`), bảo vệ bởi RLS theo `auth.uid()`.

**Testing**: `flutter test` — unit test cho `AuthErrorMapper`, `RetryPolicy`, `SyncTableMapper` (DATE/JSONB/UTC/interval), `ProfilesDao` & `SyncDao` (in-memory DB kiểm tra claim Guest data, LWW merge, thứ tự FK, dọn sạch dữ liệu khi đăng xuất mà giữ lại 11 danh mục mặc định + `theme_mode`), `AuthRepository`, `SyncRepository` (mock `SupabaseGateway` & `NetworkStatusService`), và widget test cho màn hình Auth/Verify/ForgotPassword/Settings Account Card.

**Target Platform**: Android (deep link `io.spendwise.app://login-callback/` với Custom Tabs) và Web / Chrome (PKCE redirect về `Uri.base.origin`). Fallback an toàn khi offline hoặc chưa cấu hình `--dart-define`.

**Project Type**: Flutter multi-platform app (feature-first architecture: `lib/core`, `lib/shared`, `lib/features/{auth,sync,settings}`).

**Performance Goals**:
- Khởi động và vào thẳng `/` (khi đã có phiên Guest hoặc phiên đã đăng nhập, kể cả offline) dưới `< 100ms` không bị block mạng.
- Đồng bộ Realtime khi 2 thiết bị online `< 5s`; tự đồng bộ thay đổi offline sau khi có mạng `< 15s`.
- Tác vụ mạng có timeout cứng (`15s` Auth, `20s` Sync batch) và retry tăng dần (`1s → 2s → 4s`, tối đa 3 lần cho lỗi tạm thời).

**Constraints**:
- Không sửa `schemaVersion = 1` của Drift và không sửa file migration cũ `20261220000001_initial_schema.sql`.
- Không hardcode URL/key Supabase trong source code; chỉ đọc từ `AppConfig` (`--dart-define`).
- Giữ tương thích ngược 100% với toàn bộ test hiện có của `010-wallets-categories` và `011-transactions-search-filter`.
- Tuyệt đối không xóa 11 danh mục mặc định (`is_default = true`) và cài đặt thiết bị (`theme_mode`, `pin_hash`, `biometric_enabled`, `reminder_*`) khi đăng xuất.

**Scale/Scope**: 11 bảng đồng bộ theo thứ tự phụ thuộc FK (`profiles`, `wallets`, `categories`, `recurring_rules`, `transactions`, `budgets`, `saving_goals`, `saving_goal_contributions`, `split_bills`, `split_bill_participants`, `ai_chat_messages`), 2 DAO mới (`ProfilesDao`, `SyncDao`), 2 feature module mới (`lib/features/auth/`, `lib/features/sync/`), 5 màn hình auth (`/splash`, `/auth`, `/auth/forgot-password`, `/auth/verify-email`, `/auth/reset-password`) và thẻ Tài khoản & Đồng bộ trong `SettingsScreen`.

## Constitution Check

*GATE: Evaluated before Phase 0 research and re-checked after Phase 1 design.*

| Nguyên tắc | Đánh giá Trước TK | Đánh giá Sau TK | Ghi chú kiểm chứng |
| --- | :---: | :---: | --- |
| I. Kiến trúc & Stack | **PASS** | **PASS** | Tuân thủ `lib/core`, `lib/features/{auth,sync}/{data,domain,presentation}`; chỉ dùng Riverpod + `go_router` + Drift + Supabase; key đọc từ `AppConfig`. |
| II. UI Nhất quán | **PASS** | **PASS** | Dùng `Theme`, `ColorScheme`, `TextTheme`, `AppCard`, `AppButton`, `AppTextField`, `AppDialog`, `AppSnackbar`, `AppLoading`, `ResponsiveBreakpoints` theo `MASTER.md`; hỗ trợ Light/Dark và Mobile/Web. |
| III. Kiểm soát Dependency | **PASS** | **PASS** | Chỉ thêm `supabase_flutter` và `connectivity_plus` (được Team Lead Dương chốt), không cài `google_sign_in` hay package trùng vai trò. |
| IV. Đa nền tảng An toàn | **PASS** | **PASS** | Google OAuth xử lý luồng riêng cho Web (`Uri.base.origin`) và Android (`io.spendwise.app://login-callback/` + lifecycle cancel guard); `NetworkStatusService` hỗ trợ `kIsWeb`; thiếu `.env` fallback sạch sang Guest. |
| V. Ổn định (Zero-Crash) | **PASS** | **PASS** | Mọi tác vụ Auth/Sync trả `Result<T>`, bọc `try/catch`, có loading state, timeout (`15s`/`20s`), `RetryPolicy`, `AuthErrorMapper` tiếng Việt; lỗi từng bản ghi đánh dấu `conflict` không làm sập batch. |
| VI. Quy trình Nhóm | **PASS** | **PASS** | Đúng dải số `specs/001-auth-cloud-sync` (Dương), nhánh `feat/duong-auth-sync`, tuân thủ Conventional Commits và giữ backward-compatibility cho `010`/`011`. |
| VII. Chất lượng Code | **PASS** | **PASS** | Tách abstraction, mapper, DAO, repository rõ ràng; unit/widget tests cho Auth, LWW sync, Guest merge, sign-out cleanup, OAuth cancel/error fallback. |

**Kết quả Constitution Check**: **0 vi phạm** (đạt cả trước và sau Phase 1).

## Đề xuất Dependency (Team Lead chốt)

- `supabase_flutter`: SDK chính thức duy nhất cho Supabase Auth, Realtime và PostgREST.
- `connectivity_plus`: Theo dõi thay đổi trạng thái mạng trên Android và Web để kích hoạt tự đồng bộ và cập nhật trạng thái ngoại tuyến.

## Project Structure

### Documentation (this feature)

```text
specs/001-auth-cloud-sync/
├── spec.md                              # Đặc tả tính năng đã duyệt (16/16 checks)
├── checklists/
│   └── requirements.md                  # Checklist chất lượng spec
├── plan.md                              # Tệp này
├── research.md                          # Phase 0: SDK, OAuth Android/Web, Pull-First LWW, Realtime, tích hợp 010/011
├── data-model.md                        # Phase 1: Models, validation, thứ tự FK 11 bảng, quy hoạch app_settings, state diagrams
├── quickstart.md                        # Phase 1: Setup Supabase/.env, lệnh kiểm tra tự động & 8 kịch bản test thủ công
└── contracts/
    └── auth_sync_contracts.md           # Phase 1: Interfaces, DAOs, Repositories, Public Providers, Routes, Migration contract
```

### Source Code (dự kiến tạo / chỉnh sửa ở bước `/speckit-implement`)

```text
android/app/src/main/
└── AndroidManifest.xml                  # [SỬA] Thêm intent-filter deep link io.spendwise.app://login-callback/

supabase/migrations/
└── 20261223000002_enable_realtime.sql   # [MỚI] Migration idempotent bật supabase_realtime cho 11 bảng đồng bộ

lib/
├── main.dart                            # [SỬA] Khởi tạo Supabase an toàn trong try/catch khi AppConfig.isSupabaseConfigured
├── core/
│   ├── database/
│   │   ├── app_database.dart            # [SỬA] Đăng ký ProfilesDao và SyncDao (giữ schemaVersion = 1)
│   │   └── daos/
│   │       ├── profiles_dao.dart        # [MỚI] CRUD cục bộ cho bảng profiles
│   │       └── sync_dao.dart            # [MỚI] Claim Guest data, pending count, LWW apply/mark, clearUserData
│   ├── platform/
│   │   ├── network_status_service.dart  # [MỚI] Abstraction + implementation connectivity_plus (Android & Web)
│   │   └── platform_services.dart       # [SỬA] Export/provider cho NetworkStatusService
│   ├── supabase/
│   │   ├── retry_policy.dart            # [MỚI] Exponential backoff retry (1s -> 2s -> 4s) cho lỗi mạng/5xx
│   │   └── supabase_gateway.dart        # [MỚI] Abstraction + implementation gói supabase_flutter & fallback offline
│   └── router/
│       ├── routes.dart                  # [SỬA] Thêm /splash, /auth, /auth/forgot-password, /auth/verify-email, /auth/reset-password
│       └── app_router.dart              # [SỬA] Redirect guard + refreshListenable nối authSessionProvider
└── features/
    ├── auth/
    │   ├── domain/
    │   │   ├── auth_models.dart         # [MỚI] AuthStatus, AuthProviderType, AuthSession, UserProfileModel, SignOutChoice
    │   │   ├── auth_repository.dart     # [MỚI] Interface AuthRepository & ProfileRepository
    │   │   └── auth_validators.dart     # [MỚI] Kiểm tra email, mật khẩu (>= 8 ký tự), xác nhận mật khẩu, displayName
    │   ├── data/
    │   │   ├── auth_error_mapper.dart   # [MỚI] Map lỗi Supabase Auth/Postgrest sang tiếng Việt thân thiện
    │   │   ├── supabase_auth_repository.dart    # [MỚI] Triển khai Guest, Email/Pass, Google OAuth, cache offline, SignOut
    │   │   └── drift_profile_repository.dart    # [MỚI] Đọc/cập nhật profiles cục bộ & đồng bộ
    │   └── presentation/
    │       ├── providers/
    │       │   └── auth_providers.dart  # [MỚI] authSessionProvider, currentUserIdProvider, userProfileProvider
    │       ├── screens/
    │       │   ├── splash_screen.dart           # [MỚI] Màn chờ khởi tạo phiên
    │       │   ├── auth_screen.dart             # [MỚI] Chào mừng, Đăng nhập, Đăng ký, Google OAuth, Guest & Upgrade mode
    │       │   ├── forgot_password_screen.dart  # [MỚI] Gửi email khôi phục mật khẩu
    │       │   ├── verify_email_screen.dart     # [MỚI] Hướng dẫn xác minh email + gửi lại
    │       │   └── reset_password_screen.dart   # [MỚI] Đặt mật khẩu mới khi mở link khôi phục
    │       └── widgets/
    │           └── account_sync_card.dart       # [MỚI] Thẻ Tài khoản, sửa tên hiển thị, trạng thái Sync & nút Đăng xuất/Nâng cấp
    ├── sync/
    │   ├── domain/
    │   │   ├── sync_models.dart         # [MỚI] SyncPhase, SyncStateSnapshot, SyncBatchOutcome, SyncConflictResolution
    │   │   └── sync_repository.dart     # [MỚI] Interface SyncRepository
    │   ├── data/
    │   │   ├── sync_table_mapper.dart   # [MỚI] Thứ tự 11 bảng + chuyển đổi UTC, DATE, JSONB, interval
    │   │   └── supabase_sync_repository.dart    # [MỚI] Chu trình Claim -> Pull-First LWW -> Push + Reconcile
    │   └── presentation/
    │       └── providers/
    │           └── sync_providers.dart  # [MỚI] isOnlineProvider, pendingSyncCountProvider, syncControllerProvider (Realtime + auto-sync)
    ├── wallets/                         # [SỬA NHẸ] Thêm optional currentUserIdGetter vào DriftWalletRepository & provider
    ├── categories/                      # [SỬA NHẸ] Thêm optional currentUserIdGetter vào DriftCategoryRepository & provider
    ├── transactions/                    # [SỬA NHẸ] Thêm optional currentUserIdGetter vào DriftTransactionRepository & provider
    └── settings/
        └── presentation/screens/
            └── settings_screen.dart     # [SỬA] Thay placeholder Tài khoản bằng AccountSyncCard

test/
├── widget_test.dart                     # [SỬA] Override authSessionProvider về Guest để tương thích guard mới
├── core/
│   ├── database/sync_dao_test.dart      # [MỚI] Test claimGuestData, LWW merge, FK order, clearUserData giữ 11 default categories
│   └── supabase/retry_policy_test.dart  # [MỚI] Test timeout & exponential backoff retry
└── features/
    ├── auth/
    │   ├── auth_validators_test.dart    # [MỚI] Unit test validate email/password/displayName
    │   ├── auth_error_mapper_test.dart  # [MỚI] Unit test mapping thông báo tiếng Việt
    │   ├── auth_repository_test.dart    # [MỚI] Unit test Guest, Email, OAuth, SignOut offline/pending
    │   └── auth_screen_test.dart        # [MỚI] Widget test AuthScreen, AccountSyncCard, Light/Dark & Mobile/Web
    └── sync/
        ├── sync_table_mapper_test.dart  # [MỚI] Unit test serialize/deserialize DATE, JSONB, UTC, interval
        └── supabase_sync_repository_test.dart # [MỚI] Unit test Pull-First LWW, Guest merge, offline/retry, soft delete
```

## Complexity Tracking

Không có vi phạm Constitution Check.

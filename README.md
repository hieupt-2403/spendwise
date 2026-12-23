# SpendWise — Ứng dụng Quản lý Chi tiêu Thông minh Tích hợp AI

**SpendWise** là đồ án nhóm gồm 3 thành viên xây dựng ứng dụng quản lý tài chính cá nhân đa nền tảng (**Android** & **Web**) theo mô hình **offline-first**, tích hợp trợ lý AI (Gemini API) để hỗ trợ ghi chép, phân loại và phân tích chi tiêu thông minh.

---

## 1. Tech Stack

- **Framework**: Flutter (Dart SDK `^3.14.0`) — Material 3 (Light & Dark mode, Responsive Mobile/Tablet/Desktop).
- **Kiến trúc**: Feature-first (`lib/core`, `lib/shared`, `lib/features/<feature>/{data,domain,presentation}`).
- **State Management**: `flutter_riverpod`
- **Routing**: `go_router`
- **Local Database (Offline-First)**: `drift` + `drift_flutter` (SQLite trên Android, WebAssembly/IndexedDB qua `sqlite3.wasm` & `drift_worker.js` trên Web).
- **Backend / Auth / Cloud Sync**: Supabase (PostgreSQL + Row Level Security).
- **AI**: Gemini API.
- **Typography & Utils**: `google_fonts` (`Be Vietnam Pro`), `intl` (`vi_VN`), `equatable`.

---

## 2. Cấu trúc Thư mục

```text
spendwise/
├── .specify/memory/constitution.md      # Hiến pháp & quy chuẩn dự án
├── design-system/spendwise/MASTER.md    # Nguồn chuẩn duy nhất về UI/Design System
├── docs/
│   ├── db-schema.md                     # Thiết kế DB offline-first & đồng bộ
│   └── run-with-env.md                  # Hướng dẫn chạy với biến môi trường
├── supabase/
│   ├── migrations/                      # SQL schema & RLS policies
│   └── seed.sql                         # Seed 10 danh mục mặc định
├── lib/
│   ├── main.dart                        # Entrypoint, ProviderScope, bắt lỗi toàn cục
│   ├── app.dart                         # MaterialApp.router + ThemeMode
│   ├── core/
│   │   ├── config/                      # Đọc biến môi trường (--dart-define)
│   │   ├── constants/                   # Hằng số dùng chung
│   │   ├── database/                    # AppDatabase, tables/, daos/
│   │   ├── errors/                      # AppException, ErrorMapper, Result<T>
│   │   ├── platform/                    # Abstraction cho Camera, Biometric, Notification, FileExport
│   │   ├── router/                      # GoRouter & routes
│   │   ├── theme/                       # AppColors, AppTypography, AppSpacing, AppRadius, AppTheme
│   │   └── utils/                       # CurrencyFormatter, DateFormatter, PlatformUtils, UuidGenerator
│   ├── shared/
│   │   ├── layout/                      # ResponsiveBreakpoints, ResponsiveScaffold
│   │   └── widgets/                     # 14 Shared Widgets chuẩn hóa theo MASTER.md
│   └── features/
│       ├── home/                        # Khung màn hình chính
│       ├── settings/                    # Cài đặt Theme, trạng thái DB & môi trường
│       └── dev_gallery/                 # Widget Gallery kiểm tra giao diện (/dev/gallery)
└── test/                                # Unit tests & Widget tests
```

---

## 3. Cài đặt và Chạy Ứng dụng

```bash
# 1. Cài đặt dependencies
flutter pub get

# 2. Sinh mã Drift (nếu có thay đổi bảng/DAO)
dart run build_runner build --delete-conflicting-outputs

# 3. Chạy trên Web (Chrome)
flutter run -d chrome

# 4. Chạy trên Android (Emulator hoặc thiết bị thật)
flutter run -d android
```

> Xem hướng dẫn truyền khóa Supabase & Gemini API qua `--dart-define` tại [docs/run-with-env.md](docs/run-with-env.md).

---

## 4. Kiểm tra Chất lượng & Test

```bash
flutter analyze
flutter test
flutter build web
```

---

## 5. Quy trình Nhóm, Git & Spec Kit

- **Mô hình nhánh Git**:
  - `main`: nhánh ổn định (CẤM push trực tiếp).
  - `dev`: nhánh tích hợp tính năng (mọi PR đều merge vào `dev` sau khi Team Lead review).
  - `feat/<tên>-*`: nhánh phát triển tính năng cá nhân.
- **Chia dải số thư mục `specs/`**:
  - **Dương**: `001 – 009` (`profiles`, `ai_chat_messages`, hạ tầng `sync`)
  - **Hiếu**: `010 – 019` (`wallets`, `categories`, `transactions`, `recurring_rules`, `app_settings`)
  - **Kiên**: `020 – 029` (`budgets`, `saving_goals`, `split_bills`)
- **Luồng làm việc Spec Kit**:
  `/speckit-specify` → `/speckit-clarify` → `/speckit-plan` → `/speckit-tasks` → `/speckit-implement`

---

## 6. Tài liệu Tham chiếu Cốt lõi

- [Hiến pháp Dự án (.specify/memory/constitution.md)](.specify/memory/constitution.md)
- [Design System MASTER (design-system/spendwise/MASTER.md)](design-system/spendwise/MASTER.md)
- [Thiết kế Cơ sở dữ liệu (docs/db-schema.md)](docs/db-schema.md)
- [Hướng dẫn Biến môi trường (docs/run-with-env.md)](docs/run-with-env.md)
- [Quy ước đóng góp (CONTRIBUTING.md)](CONTRIBUTING.md)

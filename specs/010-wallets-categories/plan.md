# Implementation Plan: Quản lý Đa ví và Danh mục Thu/Chi

**Branch**: `feat/hieu-wallets-categories` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/010-wallets-categories/spec.md`

## Summary

Triển khai tính năng **Quản lý Đa ví và Danh mục Thu/Chi** (dải số `010` của Hiếu) theo mô hình offline-first trên Android và Web. Tái sử dụng hoàn toàn bảng Drift `wallets`, `categories`, `transactions`, `AppTheme`/`MASTER.md`, `Shared Widgets`, `Result<T>` và khung 5 tab `go_router` hiện có. Bổ sung 1 danh mục mặc định `"Khác"` loại `income` (tổng 11 danh mục mặc định, không đổi `schemaVersion`), xây dựng `IconPicker`/`ColorPicker` dùng chung trong `lib/shared/widgets/`, và cung cấp các public Riverpod providers/repositories để `011` (Transactions), `020` (Budgets) và `021` (Goals) tái sử dụng ngay.

## Technical Context

**Language/Version**: Dart `^3.14.0` / Flutter (Material 3, `material_ui: ^1.1.0`)

**Primary Dependencies** (đã có trong `pubspec.yaml`, **KHÔNG thêm package mới**): `flutter_riverpod ^3.5.0`, `go_router ^18.2.1`, `drift ^2.36.0`, `drift_flutter ^0.3.1`, `google_fonts ^9.0.0`, `intl ^0.20.3`, `equatable ^3.0.0` (dev: `drift_dev`, `build_runner`, `flutter_test`, `flutter_lints`)

**Storage**: Drift (SQLite trên Android, WebAssembly/IndexedDB qua `sqlite3.wasm` & `drift_worker.js` trên Web). Chỉ lưu local ở phạm vi `010`; không đổi schema (`schemaVersion = 1`).

**Testing**: `flutter test` — unit test cho pure balance calculator, validation/repository bằng `NativeDatabase.memory()`, và widget test cho `WalletsScreen`, `CategoriesScreen`, `IconPicker`, `ColorPicker`.

**Target Platform**: Android và Web (Chrome). Không dùng API phụ thuộc phần cứng.

**Project Type**: Flutter multi-platform app (feature-first architecture).

**Performance Goals**: Tải danh sách ví/danh mục và tính lại số dư mượt mà (`60 fps`), dùng 1 truy vấn tổng hợp cho số dư toàn bộ ví (tránh N+1 query với tối đa 20 ví active).

**Constraints**: Offline-first, Guest mode, VND số nguyên (`>= 0` cho số dư ban đầu, có thể âm cho số dư hiện tại), tối đa `20` ví chưa lưu trữ, tên ví `1–30` ký tự, tên danh mục `1–24` ký tự, không hardcode màu/spacing/fontSize trong `lib/features/`.

**Scale/Scope**: 2 feature modules (`wallets`, `categories`), 3 shared widgets mới (`app_icon_registry.dart`, `icon_picker.dart`, `color_picker.dart`), mở rộng nhỏ 2 DAO (`WalletsDao`, `CategoriesDao`), 6 routes mới trong `go_router`, 2 entry cards trong `SettingsScreen`.

## Constitution Check

*GATE: Evaluated before Phase 0 research and re-checked after Phase 1 design.*

| Nguyên tắc | Đánh giá | Ghi chú |
| --- | --- | --- |
| I. Kiến trúc & Stack | **PASS** | Đúng cấu trúc `lib/features/wallets/{data,domain,presentation}` và `lib/features/categories/{data,domain,presentation}`; chỉ dùng Riverpod, `go_router`, Drift; không chạm secret/API key. |
| II. UI Nhất quán | **PASS** | Dùng 100% `Theme.of(context)`, `AppSemanticColors`, `AppSpacing`, `AppRadius`, `AppAmountField`, `CurrencyFormatter`, `AppCard`, `AppButton`, `AppEmptyState`, `AppLoading`, `AppErrorView`, `AppDialog`, `AppSnackbar`; hỗ trợ Light/Dark và responsive `< 600dp` / `>= 600dp`. |
| III. Kiểm soát Dependency | **PASS** | **0 package mới**. Kéo thả dùng `ReorderableListView` sẵn có của Flutter; `IconPicker`/`ColorPicker` dùng `Icons.*_rounded` & `AppColors.lightChartPalette`. |
| IV. Đa nền tảng An toàn | **PASS** | Không sử dụng API phần cứng; Drift Web đã cấu hình sẵn `sqlite3.wasm` và `drift_worker.js`. Kéo thả dùng `ReorderableDragStartListener` chạy cả chuột và cảm ứng. |
| V. Ổn định (Zero-Crash) | **PASS** | Mọi thao tác async trả `Result<T>`, bọc `try/catch` + `ErrorMapper`; mọi màn hình có đủ `loading`, `empty`, `error` kèm nút thử lại. |
| VI. Quy trình Nhóm | **PASS** | Đúng dải số `specs/010-wallets-categories` (Hiếu), giữ nhánh `feat/hieu-wallets-categories`. |
| VII. Chất lượng Code | **PASS** | Tách file rõ ràng, đặt tên chuẩn Dart, unit test cho hàm tính số dư/tổng tài sản và repository. |

**Kết quả Constitution Check**: **0 vi phạm** (cả trước và sau Phase 1).

## Đề xuất cần Team Lead duyệt

- **Package mới**: Không có. Toàn bộ yêu cầu của `010-wallets-categories` được đáp ứng bằng các package hiện có trong `pubspec.yaml` và widget tích hợp của Flutter.
- **Lưu ý dữ liệu seed**: Cần thống nhất với Dương (`001`/sync) về UUID cố định của danh mục mặc định thứ 11 (`"Khác"` loại `income`: `00000000-0000-4000-8000-000000000011`) để `AppDatabase` và `supabase/seed.sql` khớp 100%.

## Project Structure

### Documentation (this feature)

```text
specs/010-wallets-categories/
├── spec.md                                 # Đặc tả đã clarify (5/5)
├── checklists/
│   └── requirements.md                     # Checklist 16/16 pass
├── plan.md                                 # Tệp này
├── research.md                             # Quyết định kỹ thuật & lựa chọn thay thế
├── data-model.md                           # Domain models, validation & state transitions
├── quickstart.md                           # Hướng dẫn chạy & kiểm tra thủ công
└── contracts/
    └── wallets_categories_contracts.md     # Interfaces, providers, routes cho 011/020/021
```

### Source Code (dự kiến tạo / chỉnh sửa ở bước `/speckit-implement`)

```text
supabase/
└── seed.sql                                # [SỬA] Thêm danh mục mặc định thứ 11: "Khác" (income)

lib/
├── core/
│   ├── database/
│   │   ├── app_database.dart               # [SỬA] Thêm seed "Khác" (income) idempotent (không đổi schemaVersion)
│   │   └── daos/
│   │       ├── wallets_dao.dart            # [SỬA] Thêm hasTransactions, watchAllTransactionsForBalance, countActive, archiveWallet, restoreWallet, reorderWallets
│   │       └── categories_dao.dart         # [SỬA] Thêm getById, hasTransactions, archiveCategory, restoreCategory (check trùng tên ở Repository)
│   └── router/
│       ├── routes.dart                     # [SỬA] Thêm /wallets*, /categories* + path helpers
│       └── app_router.dart                 # [SỬA] Đăng ký 6 GoRoute (ngoài ShellRoute, giữ nguyên 5 tab)
├── shared/
│   └── widgets/
│       ├── app_icon_registry.dart          # [MỚI] Ánh xạ icon key <-> IconData (tree-shake safe)
│       ├── icon_picker.dart                # [MỚI] IconPicker dùng chung (010, 011, 021)
│       ├── color_picker.dart               # [MỚI] ColorPicker dùng palette 12 màu MASTER.md
│       └── widgets.dart                    # [SỬA] Export 3 tệp mới
└── features/
    ├── settings/
    │   └── presentation/screens/
    │       └── settings_screen.dart        # [SỬA] Thêm 2 AppCard điều hướng tới /wallets và /categories
    ├── wallets/
    │   ├── domain/
    │   │   ├── wallet_model.dart           # [MỚI] WalletType, WalletModel, WalletWithBalance, WalletConstraints
    │   │   ├── wallet_balance_calculator.dart # [MỚI] Pure functions: calculateWalletBalance, calculateTotalAssets
    │   │   └── wallet_repository.dart      # [MỚI] Interface WalletRepository (trả Result<T>)
    │   ├── data/
    │   │   ├── wallet_mapper.dart          # [MỚI] Drift Wallet <-> WalletModel
    │   │   └── drift_wallet_repository.dart # [MỚI] Triển khai dùng WalletsDao + validation
    │   └── presentation/
    │       ├── providers/
    │       │   └── wallet_providers.dart   # [MỚI] walletsProvider, archivedWalletsProvider, walletBalanceProvider, totalAssetsProvider, walletControllerProvider
    │       ├── screens/
    │       │   ├── wallets_screen.dart     # [MỚI] Tổng tài sản, tab Đang hoạt động / Đã lưu trữ, ReorderableListView
    │       │   └── wallet_form_screen.dart # [MỚI] Tạo/sửa ví (AppAmountField, IconPicker, ColorPicker, khóa đổi loại khi có tx)
    │       └── widgets/
    │           ├── total_assets_card.dart  # [MỚI] Thẻ hiển thị tổng tài sản (tabular figures, ẩn/hiện nếu cần)
    │           └── wallet_list_tile.dart   # [MỚI] Hàng ví kèm drag handle, số dư (màu danger nếu < 0), menu sửa/lưu trữ/khôi phục/xóa
    └── categories/
        ├── domain/
        │   ├── category_model.dart         # [MỚI] CategoryType, CategoryModel, CategoryConstraints, protectedOther IDs
        │   └── category_repository.dart    # [MỚI] Interface CategoryRepository (trả Result<T>)
        ├── data/
        │   ├── category_mapper.dart        # [MỚI] Drift Category <-> CategoryModel
        │   └── drift_category_repository.dart # [MỚI] Triển khai dùng CategoriesDao + validation
        └── presentation/
            ├── providers/
            │   └── category_providers.dart # [MỚI] categoriesProvider, expenseCategoriesProvider, incomeCategoriesProvider, archivedCategoriesProvider, categoryControllerProvider
            ├── screens/
            │   ├── categories_screen.dart  # [MỚI] 2 tab Chi/Thu + bộ lọc Đã lưu trữ
            │   └── category_form_screen.dart # [MỚI] Tạo/sửa danh mục tùy chỉnh
            └── widgets/
                └── category_list_tile.dart # [MỚI] Hàng danh mục kèm badge Mặc định/Khác và menu hành động

test/
├── features/
│   ├── wallets/
│   │   ├── wallet_balance_calculator_test.dart # [MỚI] Pure function unit tests
│   │   ├── drift_wallet_repository_test.dart   # [MỚI] CRUD, limit 20, duplicate, lock type, block delete, reorder
│   │   └── wallets_screen_test.dart            # [MỚI] Empty/data/error states
│   └── categories/
│       ├── drift_category_repository_test.dart # [MỚI] 11 defaults, Khác protected, duplicate per type, block delete used
│       └── categories_screen_test.dart         # [MỚI] 2 tab Chi/Thu, archived filter
└── shared/widgets/
    └── icon_color_picker_test.dart             # [MỚI] Widget tests cho IconPicker & ColorPicker
```

**Structure Decision**: Áp dụng kiến trúc feature-first đúng Nguyên tắc I của Hiến pháp. Tách `wallets` và `categories` thành 2 feature độc lập cùng `data/domain/presentation` để `011`/`020` có thể import đúng phần cần thiết mà không kéo phụ thuộc chéo.

## Complexity Tracking

Không có vi phạm Constitution Check nên không cần ngoại lệ phức tạp.

---

description: "Task list for feature 010-wallets-categories (Quản lý Đa ví và Danh mục Thu/Chi)"
---

# Tasks: Quản lý Đa ví và Danh mục Thu/Chi

**Input**: Design documents from `specs/010-wallets-categories/` (`spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/wallets_categories_contracts.md`, `quickstart.md`)

**Prerequisites**: Không thêm package mới ngoài `pubspec.yaml` (tuân thủ Nguyên tắc III của `.specify/memory/constitution.md`).

**Organization**: Các tác vụ được chia theo phase & user story để triển khai độc lập, có test đi trước/đi kèm và đảm bảo mỗi màn hình UI có đủ trạng thái `loading`, `empty`, `error` theo `MASTER.md`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Có thể làm song song (khác file, không phụ thuộc tác vụ chưa xong).
- **[Story]**: Gắn nhãn user story (`[US1]`, `[US2]`, `[US3]`, `[US4]`) cho các phase tương ứng.

---

## Phase 1: Setup & Bổ sung DAO (Foundational)

**Purpose**: Cập nhật dữ liệu seed 11 danh mục mặc định và bổ sung các hàm truy vấn còn thiếu vào DAO hiện có (không đổi `schemaVersion = 1`).

- [x] T001 [P] Thêm bản ghi seed danh mục mặc định thứ 11 `"Khác"` (`id = '00000000-0000-4000-8000-000000000011'`, `user_id = NULL`, `type = 'income'`, `icon = 'category'`, `color = '#475569'`, `is_default = TRUE`, `sort_order = 11`) vào `supabase/seed.sql`
- [x] T002 [P] Cập nhật `_seedDefaultCategories()` trong `lib/core/database/app_database.dart` thêm `"Khác"` loại `'income'` (UUID `00000000-0000-4000-8000-000000000011`) và gọi idempotent qua `InsertMode.insertOrIgnore` trong `beforeOpen` để DB cũ cũng có đủ 11 danh mục mặc định
- [x] T003 [P] Bổ sung vào `lib/core/database/daos/wallets_dao.dart` các hàm: `hasTransactions(String walletId)` (kiểm tra cả `wallet_id` lẫn `to_wallet_id`, kể cả bản ghi soft delete), `watchAllTransactionsForBalance()`, `countActive()`, `archiveWallet(String id)`, `restoreWallet(String id)` và `reorderWallets(List<String> orderedIds)` (chạy trong transaction cập nhật `sort_order`, `updated_at`, `sync_status = pending`)
- [x] T004 [P] Bổ sung vào `lib/core/database/daos/categories_dao.dart` các hàm: `getById(String id)`, `hasTransactions(String categoryId)` (kiểm tra kể cả bản ghi soft delete), `archiveCategory(String id)` và `restoreCategory(String id)`
- [x] T005 Chạy `dart run build_runner build --delete-conflicting-outputs` để sinh lại mã `.g.dart` cho `AppDatabase`, `WalletsDao`, `CategoriesDao` (phụ thuộc T002–T004)

**Checkpoint**: Tầng dữ liệu local và seed đã sẵn sàng cho cả Ví và Danh mục.

---

## Phase 2: Shared Widgets — IconPicker & ColorPicker

**Purpose**: Dựng bộ chọn icon và màu dùng chung trong `lib/shared/widgets/` để `010` (Ví & Danh mục), `011` (Giao dịch) và `021` (Mục tiêu tiết kiệm) tái sử dụng.

- [x] T006 [P] Tạo `lib/shared/widgets/app_icon_registry.dart` chứa `AppIconOption`, danh sách `walletIcons`, `categoryIcons` (dùng `Icons.*_rounded` khớp `MASTER.md` mục 7.2, an toàn tree-shaking Web) và hàm `resolve(String iconKey)` (fallback `Icons.category_rounded`)
- [x] T007 [P] Tạo `lib/shared/widgets/color_picker.dart` hiển thị bảng 12 màu từ `AppColors.lightChartPalette` / `AppSemanticColors.of(context).chartPalette`, lưu mã HEX chuẩn, vùng chạm tối thiểu `48 x 48 dp`
- [x] T008 Tạo `lib/shared/widgets/icon_picker.dart` hiển thị lưới chọn icon bo góc mềm dựa trên `AppIconRegistry`, nổi bật mục đang chọn bằng màu accent, vùng chạm tối thiểu `48 x 48 dp` (phụ thuộc T006)
- [x] T009 Export `app_icon_registry.dart`, `color_picker.dart`, `icon_picker.dart` trong `lib/shared/widgets/widgets.dart` (phụ thuộc T006–T008)
- [x] T010 [P] Viết widget test cho `IconPicker` và `ColorPicker` (render đầy đủ, phản hồi `onSelected`, hỗ trợ Light/Dark mode) trong `test/shared/widgets/icon_color_picker_test.dart` (phụ thuộc T007–T008)

**Checkpoint**: Bộ chọn icon/màu dùng chung đã hoàn tất và có test.

---

## Phase 3: User Story 1 — Quản lý Ví & Tổng tài sản (Priority: P1) 🎯 MVP

**Goal**: Xem danh sách ví đang hoạt động kèm số dư hiện tại và tổng tài sản, tạo ví đầu tiên, sửa thông tin/số dư ban đầu, tính số dư tự động bằng hàm thuần và chạy tốt offline/Guest.

**Independent Test**: Mở `/wallets` khi dữ liệu trống, tạo ví đầu tiên (để trống số dư -> `0 ₫`, số âm -> lỗi, trùng tên -> lỗi, quá 30 ký tự -> lỗi, quá 20 ví -> lỗi), sửa số dư ban đầu và kiểm chứng số dư tự tính lại khi có giao dịch thu/chi/chuyển khoản.

### Tests cho User Story 1

- [x] T011 [P] [US1] Viết unit test hàm tính thuần số dư ví & tổng tài sản (thu, chi, chuyển khoản nội bộ không đổi tổng tài sản, giao dịch đã soft delete, số dư âm, số dư hàng chục tỷ VND, loại ví đã lưu trữ khỏi tổng tài sản) trong `test/features/wallets/wallet_balance_calculator_test.dart`
- [x] T012 [P] [US1] Viết unit test `DriftWalletRepository` bằng `NativeDatabase.memory()` (tạo/sửa, default `0` khi trống, chặn âm, chặn tên `> 30` ký tự, chặn trùng tên case-insensitive/trim, chặn vượt `20` ví active) trong `test/features/wallets/drift_wallet_repository_test.dart`

### Implementation cho User Story 1

- [x] T013 [P] [US1] Tạo `WalletType`, `WalletModel`, `WalletWithBalance`, `WalletTransactionEntry`, `WalletConstraints` (`maxActiveWallets = 20`, tên `1–30` ký tự, `initialBalance >= 0` đến `999_999_999_999`) và `normalizeEntityName` trong `lib/features/wallets/domain/wallet_model.dart`
- [x] T014 [P] [US1] Tạo hàm thuần `calculateWalletBalance(...)` và `calculateTotalAssets(...)` trong `lib/features/wallets/domain/wallet_balance_calculator.dart`
- [x] T015 [P] [US1] Tạo interface `WalletRepository` (mọi thao tác ghi trả về `Result<T>`) trong `lib/features/wallets/domain/wallet_repository.dart` (phụ thuộc T013)
- [x] T016 [P] [US1] Tạo `wallet_mapper.dart` ánh xạ Drift `Wallet` ↔ `WalletModel` và `WalletsCompanion` trong `lib/features/wallets/data/wallet_mapper.dart` (phụ thuộc T013)
- [x] T017 [US1] Triển khai `DriftWalletRepository` trong `lib/features/wallets/data/drift_wallet_repository.dart` dùng `WalletsDao`, `ErrorMapper`, `UuidGenerator.v4()`, kiểm tra đầy đủ ràng buộc nghiệp vụ và trả `Result<T>` (phụ thuộc T005, T013–T016)
- [x] T018 [US1] Tạo `walletRepositoryProvider`, `walletsProvider`, `archivedWalletsProvider`, `allWalletsMapProvider` (gồm cả ví đã lưu trữ cho `011`/`020`), `walletByIdProvider`, `walletBalanceProvider`, `totalAssetsProvider` và `walletControllerProvider` trong `lib/features/wallets/presentation/providers/wallet_providers.dart` (phụ thuộc T017)
- [x] T019 [P] [US1] Tạo `TotalAssetsCard` (dùng `AppCard`, `CurrencyFormatter`, `AppTypography.tabular`, hiển thị màu `danger` nếu tổng tài sản `< 0`) trong `lib/features/wallets/presentation/widgets/total_assets_card.dart`
- [x] T020 [US1] Tạo `WalletFormScreen` (tạo/sửa ví dùng `AppTextField`, `AppAmountField` cho số dư ban đầu, `IconPicker`, `ColorPicker`, `AppButton` với loading/error state; để trống số dư -> `0 ₫`, chặn âm/trùng tên/quá 30 ký tự) trong `lib/features/wallets/presentation/screens/wallet_form_screen.dart` (phụ thuộc T008, T018)
- [x] T021 [US1] Viết widget test kiểm tra các trạng thái `loading`, `empty` (có nút tạo ví đầu tiên), `data` (tổng tài sản đúng) và `error` (có nút Thử lại) cho `WalletsScreen` trong `test/features/wallets/wallets_screen_test.dart` (phụ thuộc T024)

**Checkpoint**: Logic lõi Ví và form tạo/sửa ví đã sẵn sàng; ghép cùng Phase 4 để hoàn thiện `WalletsScreen`.

---

## Phase 4: User Story 3 — Lưu trữ, Khôi phục, Xóa mềm & Kéo thả Ví (Priority: P2)

**Goal**: Hỗ trợ ẩn/lưu trữ ví (loại khỏi tổng tài sản), tab/bộ lọc **Đã lưu trữ** & **Khôi phục**, khóa đổi loại ví khi đã có giao dịch, chặn xóa ví đã có giao dịch, xóa mềm ví rỗng và kéo thả sắp xếp ví bằng `ReorderableListView`.

**Independent Test**: Tạo 3 ví, kéo thả đổi thứ tự và mở lại để xác nhận thứ tự giữ nguyên; lưu trữ 1 ví và kiểm tra tổng tài sản giảm; khôi phục ví; kiểm tra khóa đổi loại và chặn xóa ví có giao dịch; xóa mềm ví chưa có giao dịch.

- [x] T022 [US3] Hoàn thiện logic `archiveWallet`, `restoreWallet` (chặn khi đủ `20` ví active hoặc trùng tên ví active), `deleteWallet` (chặn khi `hasTransactions == true` kèm thông báo rõ lý do), `updateWallet` (chặn đổi `type` khi `hasTransactions == true`) và `reorderWallets` trong `lib/features/wallets/data/drift_wallet_repository.dart` và bổ sung test tương ứng vào `test/features/wallets/drift_wallet_repository_test.dart`
- [x] T023 [P] [US3] Tạo `WalletListTile` (`AppCard` + `CategoryIcon`/`AppIconRegistry`, tên ví cắt gọn `ellipsis`, nhãn loại ví, số dư `tabular figures` màu `danger` khi âm, `ReorderableDragStartListener` trên icon kéo thả `>= 48dp`, menu hành động Sửa / Lưu trữ / Khôi phục / Xóa) trong `lib/features/wallets/presentation/widgets/wallet_list_tile.dart`
- [x] T024 [US3] Tạo `WalletsScreen` gồm `TotalAssetsCard`, chuyển chế độ **Đang hoạt động** / **Đã lưu trữ**, `ReorderableListView.builder` cho kéo thả trên Android & Web, đầy đủ trạng thái `AppLoading`, `AppEmptyState` (có nút tạo ví đầu tiên), `AppErrorView` (có nút Thử lại), `AppDialog` xác nhận xóa/thông báo lý do chặn xóa gợi ý Lưu trữ, và `AppSnackbar` phản hồi trong `lib/features/wallets/presentation/screens/wallets_screen.dart` (phụ thuộc T018, T019, T023)
- [x] T025 [US3] Cập nhật `WalletFormScreen` (`lib/features/wallets/presentation/screens/wallet_form_screen.dart`) khóa ô chọn loại ví kèm dòng giải thích rõ lý do khi `hasTransactions == true`
- [x] T026 [US3] Mở rộng `test/features/wallets/wallets_screen_test.dart` kiểm tra kéo thả sắp xếp, chuyển mục **Đã lưu trữ**, chặn xóa ví có giao dịch và hiển thị số dư âm màu `danger`

**Checkpoint**: Tính năng Ví hoàn chỉnh end-to-end (MVP + lưu trữ/khôi phục/kéo thả).

---

## Phase 5: User Story 2 — Quản lý Danh mục Thu/Chi (Priority: P1)

**Goal**: Hiển thị 2 tab **Chi** và **Thu** với 11 danh mục mặc định (`"Khác"` cho cả hai loại không thể ẩn/xóa/đổi loại), tạo/sửa/lưu trữ/khôi phục danh mục tùy chỉnh, chặn trùng tên trong cùng loại, chặn xóa danh mục mặc định và danh mục tùy chỉnh đã có giao dịch.

**Independent Test**: Mở `/categories`, kiểm tra đủ 11 danh mục mặc định ở 2 tab Chi/Thu, xác nhận `"Khác"` không có thao tác ẩn/xóa/đổi loại, ẩn và khôi phục `"Ăn uống"`, tạo danh mục tùy chỉnh trùng tên (bị từ chối), tạo `"Quà tặng"` ở cả 2 tab (hợp lệ).

### Tests cho User Story 2

- [x] T027 [P] [US2] Viết unit test `DriftCategoryRepository` bằng `NativeDatabase.memory()` (seed 11 danh mục mặc định, chặn ẩn/xóa/đổi loại `"Khác"` ở cả Chi/Thu, chặn xóa mặc định khác, chặn trùng tên cùng loại không phân biệt hoa/thường và khoảng trắng thừa, cho trùng tên khác loại, chặn xóa danh mục tùy chỉnh đã có giao dịch, chặn khôi phục khi trùng tên active, tên `1–24` ký tự) trong `test/features/categories/drift_category_repository_test.dart`

### Implementation cho User Story 2

- [x] T028 [P] [US2] Tạo `CategoryType`, `CategoryModel` (kèm `kDefaultOtherExpenseCategoryId`, `kDefaultOtherIncomeCategoryId`, getter `isProtectedOther`, `canArchive`, `canDelete`, `canChangeType`) và `CategoryConstraints` (tên `1–24` ký tự) trong `lib/features/categories/domain/category_model.dart`
- [x] T029 [P] [US2] Tạo interface `CategoryRepository` (mọi thao tác ghi trả về `Result<T>`) trong `lib/features/categories/domain/category_repository.dart` (phụ thuộc T028)
- [x] T030 [P] [US2] Tạo `category_mapper.dart` ánh xạ Drift `Category` ↔ `CategoryModel` và `CategoriesCompanion` trong `lib/features/categories/data/category_mapper.dart` (phụ thuộc T028)
- [x] T031 [US2] Triển khai `DriftCategoryRepository` trong `lib/features/categories/data/drift_category_repository.dart` dùng `CategoriesDao`, `ErrorMapper`, `UuidGenerator.v4()`, kiểm tra đầy đủ ràng buộc nghiệp vụ và trả `Result<T>` (phụ thuộc T005, T028–T030)
- [x] T032 [US2] Tạo `categoryRepositoryProvider`, `categoriesProvider`, `expenseCategoriesProvider`, `incomeCategoriesProvider`, `archivedCategoriesProvider`, `allCategoriesMapProvider` (gồm cả danh mục đã lưu trữ cho `011`/`020`), `categoryByIdProvider` và `categoryControllerProvider` trong `lib/features/categories/presentation/providers/category_providers.dart` (phụ thuộc T031)
- [x] T033 [P] [US2] Tạo `CategoryListTile` (hiển thị `CategoryIcon`/`AppIconRegistry`, badge `Mặc định` hoặc `Hệ thống - Bắt buộc` cho `"Khác"`, menu hành động Sửa / Ẩn / Khôi phục / Xóa tôn trọng `canArchive`, `canDelete`) trong `lib/features/categories/presentation/widgets/category_list_tile.dart`
- [x] T034 [US2] Tạo `CategoriesScreen` (2 tab **Chi** / **Thu**, bộ lọc **Đang hoạt động** / **Đã lưu trữ**, đầy đủ `AppLoading`, `AppEmptyState`, `AppErrorView`, `AppDialog`, `AppSnackbar`) trong `lib/features/categories/presentation/screens/categories_screen.dart` (phụ thuộc T032, T033)
- [x] T035 [US2] Tạo `CategoryFormScreen` (tạo/sửa danh mục tùy chỉnh với `AppTextField`, `IconPicker`, `ColorPicker`, khóa đổi loại đối với danh mục mặc định hoặc danh mục tùy chỉnh đã có giao dịch, validation `1–24` ký tự và trùng tên) trong `lib/features/categories/presentation/screens/category_form_screen.dart` (phụ thuộc T008, T032)
- [x] T036 [US2] Viết widget test cho `CategoriesScreen` (2 tab Chi/Thu, lọc Đã lưu trữ, danh mục `"Khác"` không thể ẩn/xóa, trạng thái loading/empty/error và trạng thái chỉ còn `"Khác"` vẫn hiển thị gợi ý tạo danh mục mới) trong `test/features/categories/categories_screen_test.dart` (phụ thuộc T034)

**Checkpoint**: Tính năng Danh mục Thu/Chi hoàn chỉnh end-to-end.

---

## Phase 6: Route & Điểm truy cập từ tab Cài đặt (US4)

**Purpose**: Gắn các màn hình Ví và Danh mục vào `go_router` mà không thay đổi 5 tab hiện có, thêm lối vào trong `SettingsScreen`.

- [x] T037 [US4] Bổ sung hằng số và helper đường dẫn `/wallets`, `/wallets/new`, `/wallets/:id/edit`, `/categories`, `/categories/new`, `/categories/:id/edit` vào `lib/core/router/routes.dart`
- [x] T038 [US4] Đăng ký 6 `GoRoute` ngoài `ShellRoute` trong `lib/core/router/app_router.dart` trỏ tới `WalletsScreen`, `WalletFormScreen`, `CategoriesScreen`, `CategoryFormScreen` (phụ thuộc T020, T024, T034, T035, T037)
- [x] T039 [US4] Thêm 2 thẻ `AppCard(variant: interactive)` (**Quản lý ví** và **Danh mục thu/chi**) vào `lib/features/settings/presentation/screens/settings_screen.dart` điều hướng tới `AppRoutes.wallets` và `AppRoutes.categories` (giữ nguyên thẻ `Widget Gallery` để không ảnh hưởng `test/widget_test.dart`; phụ thuộc T037, T038)

**Checkpoint**: Người dùng truy cập mượt mà cả 2 tính năng từ tab Cài đặt và URL deep-link trên Web.

---

## Phase 7: Polish, Docs & Kiểm chứng cuối

**Purpose**: Đồng bộ tài liệu, rà soát chất lượng code và chạy đầy đủ kiểm tra theo `quickstart.md`.

- [x] T040 [P] Cập nhật `docs/db-schema.md` ghi chú bộ seed đã mở rộng lên **11 danh mục mặc định** (bổ sung `"Khác"` loại `income` với UUID `00000000-0000-4000-8000-000000000011`, không thay đổi `schemaVersion`)
- [x] T041 Rà soát toàn bộ file mới/sửa trong `lib/features/wallets/`, `lib/features/categories/`, `lib/shared/widgets/`: không hardcode màu/fontSize/spacing, không còn `print()`, `TODO` treo hay import thừa
- [x] T042 Chạy `flutter analyze`, `flutter test` và `flutter build web` (tất cả phải pass sạch lỗi)
- [ ] T043 Chạy thử ứng dụng trên **Chrome** và **Android emulator** theo kịch bản kiểm tra thủ công trong `specs/010-wallets-categories/quickstart.md` (Light/Dark mode, responsive `< 600dp` và `> 1024dp`, kéo thả sắp xếp ví bằng cả chuột và cảm ứng, offline/Guest)

---

## Dependencies & Execution Order

- **Phase 1 (Setup & DAOs)** → bắt buộc hoàn thành trước Phase 3, 4, 5 (vì `build_runner` sinh `.g.dart`).
- **Phase 2 (Shared Pickers)** → có thể chạy **song song** với Phase 1; bắt buộc hoàn thành trước `WalletFormScreen` (T020) và `CategoryFormScreen` (T035).
- **Phase 3 (US1 — Wallets MVP)** & **Phase 5 (US2 — Categories)** → có thể triển khai **song song** sau Phase 1 + Phase 2.
- **Phase 4 (US3 — Wallets Archive/Reorder/Guards)** → tiếp nối Phase 3 (chỉnh sửa cùng `drift_wallet_repository.dart`, `wallet_form_screen.dart`).
- **Phase 6 (Routes & Settings)** → sau khi hoàn tất màn hình ở Phase 4 và Phase 5.
- **Phase 7 (Polish & Verification)** → chạy cuối cùng sau khi mọi phase hoàn thành.

## MVP Scope

Để bàn giao sớm có thể demo được ngay: hoàn thành **Phase 1 + Phase 2 + Phase 3 + T024** (tạo/sửa/xem danh sách ví, tổng tài sản, tính số dư tự động). Sau đó bổ sung **Phase 4 (lưu trữ/kéo thả)** và **Phase 5 (danh mục)**, rồi tích hợp route ở **Phase 6**.

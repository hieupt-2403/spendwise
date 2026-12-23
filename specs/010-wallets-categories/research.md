# Technical Research: Quản lý Đa ví và Danh mục Thu/Chi

**Feature**: `010-wallets-categories` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

## 1. Bổ sung danh mục `"Khác"` (loại Thu) mà không đổi cấu trúc bảng

- **Decision**: Giữ nguyên schema Drift `schemaVersion = 1` (không thêm/xóa/đổi cột bảng `wallets`, `categories`, `transactions`). Bổ sung bản ghi seed thứ 11: danh mục mặc định `"Khác"` loại `income` với UUID cố định `00000000-0000-4000-8000-000000000011` (`icon: 'category'`, `color: '#475569'`, `is_default: true`, `sort_order: 11`) vào cả `AppDatabase._seedDefaultCategories()` (gọi thêm idempotent bằng `InsertMode.insertOrIgnore` trong `beforeOpen` hoặc helper đảm bảo DB cũ đã khởi tạo vẫn tự có đủ 11 danh mục) và `supabase/seed.sql`.
- **Rationale**: Tuân thủ quyết định `Q1` trong phiên `/speckit-clarify` mà không cần migration phá vỡ bảng cũ hay tăng rủi ro xung đột với `docs/db-schema.md`.
- **Alternatives considered**:
  - Thêm giá trị `'both'` vào cột `categories.type`: Bị loại vì phá vỡ `CHECK (type IN ('income', 'expense'))` trên cả Drift và Supabase, làm phức tạp bộ lọc 2 tab Chi/Thu và biểu đồ/ngân sách (`020`).
  - Nâng `schemaVersion` lên `2` chỉ để thêm 1 dòng seed: Không cần thiết vì `InsertMode.insertOrIgnore` theo UUID cố định là idempotent và an toàn cho cả DB mới lẫn DB đã tồn tại.

## 2. Quy tắc nhận diện danh mục `"Khác"` không thể ẩn/xóa

- **Decision**: Dùng cặp UUID cố định (`kDefaultOtherExpenseCategoryId = '00000000-0000-4000-8000-000000000010'`, `kDefaultOtherIncomeCategoryId = '00000000-0000-4000-8000-000000000011'`) kết hợp cờ `isDefault == true` và hàm helper `CategoryModel.isProtectedOther`. Không dựa vào so sánh chuỗi tên `"Khác"` đơn thuần để tránh lỗi nếu dữ liệu tương lai đổi nhãn.
- **Rationale**: Chính xác tuyệt đối, an toàn khi quốc tế hóa hoặc đổi chữ hiển thị, và tách biệt với danh mục tùy chỉnh nếu người dùng tạo ở trạng thái đặc biệt.
- **Alternatives considered**: So sánh `name.toLowerCase() == 'khác'`: Bị loại vì dễ xung đột tên và kém bền vững.

## 3. Tính số dư hiện tại & tổng tài sản bằng hàm thuần (Pure Functions)

- **Decision**: Đặt hàm tính thuần trong `lib/features/wallets/domain/wallet_balance_calculator.dart`:
  - `calculateWalletBalance({required int initialBalance, required String walletId, required Iterable<WalletTransactionEntry> transactions})` → `int`
  - `calculateTotalAssets(Iterable<WalletWithBalance> wallets)` → `int` (chỉ cộng các ví có `isArchived == false` và `deletedAt == null`).
  Tái sử dụng cùng quy tắc với `WalletsDao.computeBalance` / `WalletsDao.watchBalance` (chỉ tính giao dịch có `deletedAt == null`). Ở `WalletsDao` bổ sung `watchAllBalances()` (hoặc `watchTransactionsForBalance()`) dùng truy vấn SQL hợp nhất 1 lần cho toàn bộ ví để tránh N+1 query khi có tới 20 ví.
- **Rationale**: Hàm thuần dễ viết unit test cho các kịch bản biên (số dư âm, số dư hàng chục tỷ VND, chuyển khoản nội bộ không đổi tổng tài sản, giao dịch đã xóa mềm). Truy vấn tổng hợp tránh mở 20 stream SQLite riêng lẻ.
- **Alternatives considered**: Lưu cột cache `balance` trên bảng `wallets`: Bị loại theo `docs/db-schema.md` mục 4.1 vì dễ lệch số dư khi offline/sync.

## 4. Kiểm tra giao dịch liên kết khi khóa đổi loại ví / chặn xóa ví và danh mục

- **Decision**: Bổ sung vào `WalletsDao` hàm `Future<bool> hasTransactions(String walletId)` và vào `CategoriesDao` hàm `Future<bool> hasTransactions(String categoryId)`. Trong tính năng `010`, kiểm tra **tất cả bản ghi giao dịch trỏ tới `wallet_id`, `to_wallet_id` hoặc `category_id` trong bảng `transactions` (kể cả đã soft delete)** để đảm bảo toàn vẹn khóa ngoại (`ON DELETE RESTRICT` trên Supabase) và tránh lỗi đồng bộ sau này (`001`).
- **Rationale**: Khớp trực tiếp với yêu cầu ở `spec.md` (`US3-AS4`, Edge Cases) và `supabase/migrations/20261220000001_initial_schema.sql` (`REFERENCES ... ON DELETE RESTRICT`).
- **Alternatives considered**: Chỉ đếm giao dịch `deleted_at IS NULL`: Bị loại vì nếu xóa mềm ví/danh mục còn bản ghi giao dịch cũ có `deleted_at != null` thì lúc đẩy sync lên Supabase sẽ vẫn giữ tham chiếu khóa ngoại và có thể gây lỗi hoặc mất liên kết lịch sử.

## 5. Kéo thả sắp xếp thứ tự ví trên cả Android và Web

- **Decision**: Sử dụng `ReorderableListView.builder` có sẵn của Flutter (`buildDefaultDragHandles: false`) kết hợp `ReorderableDragStartListener` trên icon tay nắm (`Icons.drag_handle_rounded`, vùng chạm tối thiểu `48 x 48 dp`) và một phương thức `reorderWallets(List<String> orderedIds)` chạy trong transaction SQLite cập nhật hàng loạt `sort_order`, `updated_at`, `sync_status = pending`.
- **Rationale**: Không thêm package mới (tuân thủ Nguyên tắc III của Hiến pháp), hoạt động ổn định bằng cả cảm ứng (Android) lẫn chuột (Web), và tránh xung đột cử chỉ cuộn trang trên mobile.
- **Alternatives considered**: Thêm package drag-and-drop bên thứ ba: Bị loại vì không cần thiết và vi phạm quy tắc tối thiểu dependency.

## 6. Bộ chọn Icon & Màu tái sử dụng (`IconPicker`, `ColorPicker`)

- **Decision**: Xây dựng trong `lib/shared/widgets/`:
  - `app_icon_registry.dart` — Ánh xạ khóa icon chuỗi (tên Material Symbols trong `MASTER.md` mục 7.2 + một số icon mở rộng cho ví & danh mục) sang `IconData` (`Icons.*_rounded`). Không dùng `IconData` động bằng `codePoint` để đảm bảo Flutter tree-shaking an toàn khi build Web release.
  - `icon_picker.dart` — `IconPicker` (lưới icon bo góc mềm, vùng chạm `>= 48dp`, viền/nền `primary` khi chọn, responsive bằng `Wrap` hoặc `GridView`).
  - `color_picker.dart` — `ColorPicker` (dùng trực tiếp `AppSemanticColors.of(context).chartPalette` 12 màu từ `MASTER.md` mục 2.3; lưu giá trị HEX chuẩn khớp Light palette vào DB để đồng bộ đa nền tảng, hiển thị sắc độ phù hợp khi render ở Dark mode).
- **Rationale**: Tái sử dụng ngay cho `011` (Giao dịch) và `021` (Mục tiêu tiết kiệm) theo đúng yêu cầu kế hoạch; giữ 100% tương thích `flutter build web`.
- **Alternatives considered**: Đặt picker bên trong `lib/features/wallets/`: Bị loại vì bị trùng lặp code khi `categories`, `011`, `021` cần dùng.

## 7. Tổ chức Route & Điều hướng không thay đổi 5 tab gốc

- **Decision**: Bổ sung các route hằng số trong `lib/core/router/routes.dart`:
  - `/wallets` (`AppRoutes.wallets`)
  - `/wallets/new` (`AppRoutes.walletNew`)
  - `/wallets/:id/edit` (`AppRoutes.walletEdit`)
  - `/categories` (`AppRoutes.categories`)
  - `/categories/new` (`AppRoutes.categoryNew`, nhận query `?type=expense|income`)
  - `/categories/:id/edit` (`AppRoutes.categoryEdit`)
  Đặt ngoài `ShellRoute` (full-screen với nút Back rõ ràng trên `AppBar`), truy cập từ hai thẻ `AppCard(variant: interactive)` trong `SettingsScreen` (giữ nguyên 5 tab hiện tại: Tổng quan, Giao dịch, Thống kê, Ngân sách, Cài đặt).
- **Rationale**: Không phá vỡ thanh điều hướng 5 tab đã chốt, giữ layout form sạch sẽ (`maxFormWidth = 640dp` trên Web) và dễ deep-link bằng `go_router`.
- **Alternatives considered**: Thay thế một tab hiện có hoặc lồng thêm bottom bar: Bị loại vì làm rối điều hướng chính.

## 8. Chuẩn hóa lỗi & trạng thái UI bằng `Result<T>`

- **Decision**: Mọi thao tác ghi trong `WalletRepository` / `CategoryRepository` bọc trong `try/catch`, ánh xạ lỗi qua `ErrorMapper.map(error)` và trả về `Result<T>` (`Success` / `Failure`). Lỗi nghiệp vụ (trùng tên, vượt quá 20 ví, tên sai độ dài, số dư âm, xóa ví/danh mục có giao dịch, ẩn danh mục `"Khác"`) trả về `AppException(type: AppErrorType.validation, message: '...')` với thông điệp tiếng Việt thân thiện. Không ném exception ra tầng presentation.
- **Rationale**: Tuân thủ nghiêm ngặt Nguyên tắc V (Zero-Crash) trong Hiến pháp và tái sử dụng `lib/core/errors/result.dart`.
- **Alternatives considered**: Để exception lan tới Riverpod `AsyncError`: Không đủ kiểm soát thông điệp thân thiện cho lỗi nghiệp vụ trên biểu mẫu.

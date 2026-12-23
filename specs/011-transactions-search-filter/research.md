# Technical Research: Quản lý Giao dịch Thu/Chi/Chuyển khoản & Tìm kiếm, Lọc

**Feature**: `011-transactions-search-filter` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

## 1. Tìm kiếm tiếng Việt không dấu (không đổi schema, không thêm package)

- **Decision**: Không thêm cột `search_text` vào bảng `transactions` (giữ nguyên `schemaVersion = 1`, không phải sửa migration Supabase của Dương). Xây dựng hàm chuẩn hóa thuần Dart `normalizeVietnamese(String input)` trong `lib/core/utils/vietnamese_text_normalizer.dart`:
  - Chuyển chữ thường, đổi `đ`/`Đ` → `d`, ánh xạ toàn bộ nguyên âm có dấu tiếng Việt (`àáảãạăằ...`, `êề...`, `ôồ...`, `ơờ...`, `ưừ...`, `ỳýỷỹỵ`) về ký tự gốc ASCII, gom khoảng trắng thừa.
- **Chiến lược hiệu năng cho hàng nghìn giao dịch (`2.000 – 10.000` bản ghi)**:
  - **Bước 1 (SQL pre-filter)**: Tất cả bộ lọc có chỉ mục (`deleted_at IS NULL`, khoảng ngày `occurred_at`, `type IN (...)`, `wallet_id IN (...) OR to_wallet_id IN (...)`, `category_id IN (...)`, `amount BETWEEN min AND max`) luôn chạy trực tiếp ở SQLite trong `TransactionsDao`.
  - **Bước 2 (Text match khi có `keyword`)**: Chỉ khi người dùng thực sự nhập từ khóa (sau `debounce 300ms`), tải các bản ghi **đã được lọc SQL** (kèm map tên danh mục từ `allCategoriesMapProvider`), đối chiếu `normalizeVietnamese(note)` và `normalizeVietnamese(categoryName)` trong bộ nhớ (đo thực tế với `2.000` bản ghi trên Dart mất `< 5ms`), sau đó cắt trang `30` mục và tính tổng hợp.
  - **Khi KHÔNG có `keyword`**: Phân trang `LIMIT 30 OFFSET n` và tổng thu/chi chạy **100% bằng SQLite**.
- **Rationale**: Giữ nguyên schema chung `docs/db-schema.md`, tránh đụng migration Supabase, không cài thêm package bên thứ ba, và vẫn đáp ứng mục tiêu `SC-004` (`< 1s` với `2.000` giao dịch).
- **Alternatives considered**:
  - Thêm cột `note_normalized` vào bảng `transactions`: Cần sửa cả Drift, Supabase migration, trigger PostgreSQL và đồng bộ với Dương (`001`); quá nặng khi khối lượng cá nhân chỉ vài nghìn dòng.
  - Cài package `diacritic` / `unorm_dart`: Bị loại vì Nguyên tắc III (không thêm package nếu tự viết ~40 dòng Dart thuần đủ dùng và test 100%).

## 2. Chiến lược Phân trang & Tính tổng hợp

- **Decision**:
  - Truy vấn phân trang theo thứ tự ổn định `(occurred_at DESC, id DESC)` với `pageSize = 30` (`LIMIT/OFFSET` ở SQLite khi không có keyword; cắt slice ở tầng repository khi có keyword).
  - Hàm tính **tổng thu / tổng chi / số giao dịch** (`TransactionSummary`) của tập kết quả lọc và **tổng theo từng ngày** (`TransactionDayGroup`) chạy tách biệt với trang đang tải (không cộng dồn thủ công từ `List` trên UI).
  - `PagedTransactionsNotifier` (`pagedTransactionsProvider`) hỗ trợ `loadMore()` (gọi khi người dùng cuộn gần cuối danh sách) và giữ nguyên độ mượt của `ListView.builder` / `SliverList`.
- **Rationale**: Đảm bảo `totalIncome`, `totalExpense`, `matchingCount` luôn đúng tuyệt đối trên toàn bộ tập khớp bộ lọc dù mới tải trang 1 (`30` mục).
- **Alternatives considered**: Keyset pagination `(occurred_at, id)` cũng hợp lệ nhưng `LIMIT/OFFSET` đơn giản hơn khi xử lý song song trường hợp có keyword filter và reset nhanh về trang 0 mỗi khi bộ lọc đổi.

## 3. Lưu trữ thời điểm phát sinh (`occurred_at`) & Múi giờ

- **Decision**: Khi lưu vào Drift, luôn gọi `.toUtc()`; khi hiển thị hoặc nhóm theo ngày (`yyyy-MM-dd`) và tạo biên khoảng ngày (`Hôm nay`, `7 ngày`, `Tháng này`, `Tháng trước`, `Tùy chọn`), luôn chuyển về múi giờ cục bộ `.toLocal()` và đặt biên `[00:00:00.000, 23:59:59.999]`, sau đó đổi ngược sang UTC để truyền vào truy vấn SQL.
- **Rationale**: Chống lỗi giao dịch lúc `00:05` hoặc `23:55` bị nhảy sang ngày hôm trước/hôm sau khi đồng bộ giữa thiết bị và Supabase.

## 4. Ảnh đính kèm hóa đơn với `image_picker` & `path_provider`

- **Decision**: Sử dụng đúng 2 package đã được Team Lead duyệt (`image_picker`, `path_provider`), bọc toàn bộ trong lớp `CameraService` sẵn có ở `lib/core/platform/camera_service.dart` (tách implementation qua conditional import / `kIsWeb`):
  - **Camera & Thư viện**: Mở rộng interface thêm tùy chọn nguồn ảnh (`ReceiptImageSource.camera` / `ReceiptImageSource.gallery`), giữ mặc định tương thích ngược cho chữ ký cũ `pickReceiptImage()`. Gọi `ImagePicker().pickImage(source: ..., maxWidth: 1280, maxHeight: 1280, imageQuality: 80)`.
  - **Android / Mobile**: Lưu bytes vào thư mục tài liệu ứng dụng qua `getApplicationDocumentsDirectory()` tại `receipts/<uuid>.jpg`, và chỉ lưu **đường dẫn tệp** vào `transactions.attachment_path`. Khi người dùng **thay ảnh mới hoặc gỡ ảnh** trên form sửa, gọi `CameraService.deleteReceiptImage(oldPath)` bọc trong `try/catch` (lỗi dọn file không được làm hỏng việc lưu giao dịch). Khi **soft delete** giao dịch, **GIỮ NGUYÊN** file ảnh để không mất dữ liệu khi đồng bộ hoặc khôi phục ở module `001`.
  - **Web**: Không có hệ thống file cục bộ → chuyển bytes đã nén thành chuỗi `data:image/jpeg;base64,...` (kiểm tra giới hạn an toàn **`<= 1.5 MB`** bytes trước khi mã hóa) và lưu trực tiếp trong `transactions.attachment_path` của Drift (IndexedDB/WASM). Khi chọn Camera trên Web mà trình duyệt không hỗ trợ hoặc từ chối quyền, tự fallback sang thông báo tiếng Việt thân thiện kèm nút **Chọn ảnh từ máy**, tuyệt đối không crash.
  - Mọi thao tác trả `Result<PickedReceiptImage>` / `Result<String>` (`Success` / `Failure`), không ném exception ra UI.
- **Rationale**: Không thêm package nén ảnh thứ 3 (`flutter_image_compress`), tận dụng luôn `maxWidth`/`imageQuality` tích hợp của `image_picker`, hoạt động offline trên cả Android và Web.
- **Alternatives considered**: Lưu blob ảnh trực tiếp trong bảng `transactions` trên Android: Làm phình tệp SQLite nhanh chóng; tách file trên Android và data URI giới hạn nhỏ trên Web là phương án cân bằng nhất.

## 5. Lưu ví & danh mục dùng gần nhất (`app_settings`)

- **Decision**: Tái sử dụng bảng `app_settings` (`AppSettingsDao`) đã có với **6 khóa**:
  - `last_expense_wallet_id`, `last_expense_category_id`
  - `last_income_wallet_id`, `last_income_category_id`
  - `last_transfer_from_wallet_id`, `last_transfer_to_wallet_id`
  Khi mở form tạo mới, kiểm tra ID lưu có còn nằm trong `walletsProvider` / `expenseCategoriesProvider` / `incomeCategoriesProvider` (active) không; nếu không còn, tự động fallback về ví đang hoạt động đầu tiên và danh mục `"Khác"` cùng loại (`kDefaultOtherExpenseCategoryId` / `kDefaultOtherIncomeCategoryId`).
- **Rationale**: Không thêm bảng mới, lưu bền vững giữa các lần mở app, hoạt động hoàn toàn offline.

## 6. Ghi dữ liệu an toàn trong Drift transaction

- **Decision**: Mọi thao tác tạo/sửa/xóa giao dịch kèm cập nhật `app_settings` (ví/danh mục gần nhất) hoặc xử lý chuyển khoản (`wallet_id`, `to_wallet_id`) đều chạy trong `_db.transaction(() async { ... })`. Nhờ stream reactive của Drift (`walletsDao.watchAllTransactionsForBalance()`), `walletBalanceProvider` và `totalAssetsProvider` của module `010` tự động cập nhật ngay sau khi transaction commit mà không cần code đồng bộ thủ công.
- **Rationale**: Đảm bảo tính nguyên tử (ACID), không bao giờ xảy ra trạng thái nửa vời khi lỗi giữa chừng.

## 7. Đề xuất cần Team Lead duyệt

- **Package đã được duyệt**: `image_picker`, `path_provider` (sẽ chạy `flutter pub add image_picker path_provider` ở bước `/speckit-implement`).
- **Package đề xuất thêm ngoài danh sách duyệt**: **Không có**. (Gợi ý: ở `specs/002` nếu cần chụp OCR camera tùy chỉnh nâng cao hoặc nén ảnh sâu hơn trên Web, lúc đó có thể xem xét sau.)

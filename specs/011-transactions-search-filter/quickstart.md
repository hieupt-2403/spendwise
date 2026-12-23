# Quickstart & Manual Validation Guide: `011-transactions-search-filter`

**Prerequisites**:
- Đã merge nhánh `010-wallets-categories` (`feat/hieu-wallets-categories`) vào nhánh hiện tại.
- Đã chạy `flutter pub add image_picker path_provider` (2 package đã được Team Lead duyệt) và triển khai theo `tasks.md`.

## 1. Lệnh kiểm tra tự động

```powershell
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build web
```

## 2. Chạy ứng dụng

```powershell
flutter run -d chrome
flutter run -d android
```

## 3. Kịch bản kiểm tra thủ công (khớp `spec.md`)

1. **Thêm Chi đầu tiên & số dư tự giảm (`US1/AC1, AC5, AC9`)**:
   - Tạo ví `"Ví tiền mặt"` (`1.000.000 ₫`) ở `/wallets`.
   - Mở tab **Giao dịch** → thấy `"Chưa có giao dịch"` kèm nút thêm giao dịch.
   - Bấm `+` → thử lưu khi số tiền trống / `0` / âm → bị chặn kèm thông báo tiếng Việt.
   - Bấm nút `+50.000` hai lần → ô tiền hiện `100.000 ₫`. Lưu chi `100.000 ₫` → số dư `"Ví tiền mặt"` giảm còn `900.000 ₫`.
2. **Thêm Thu, Sửa, Xóa mềm (`US1/AC2, AC3, AC4, AC6, AC8`)**:
   - Thêm **Thu** `2.000.000 ₫` vào `"Ngân hàng"` → số dư tăng đúng.
   - Mở lại form tạo Chi → ví & danh mục vừa dùng được chọn sẵn.
   - Chọn ngày quá khứ (hôm qua) → giao dịch nằm đúng nhóm ngày hôm qua; thử chọn ngày mai → bị chặn.
   - Mở **Chi tiết giao dịch** → bấm **Sửa** → xác nhận **không cho đổi loại** (`Chi`/`Thu`/`Chuyển khoản`), đổi số tiền → số dư cập nhật chênh lệch chính xác.
   - Bấm **Xóa** → xác nhận `AppDialog` → giao dịch biến mất, số dư hoàn lại.
3. **Chuyển khoản nội bộ (`US2/AC1-3`)**:
   - Tạo chuyển khoản `1.000.000 ₫` từ `"Ngân hàng"` sang `"Tiền mặt"` → ví nguồn giảm, ví đích tăng, tổng tài sản không đổi, không tính vào tổng thu/chi ngày.
   - Chọn cùng 1 ví nguồn & ví đích → bị chặn kèm thông báo lỗi.
   - Xóa chuyển khoản → cả 2 ví hoàn lại đúng.
4. **Ví/Danh mục đã lưu trữ (`US1/AC7`)**:
   - Lưu trữ 1 ví/danh mục đã từng có giao dịch → mở form tạo mới không thấy mục đã lưu trữ; giao dịch cũ vẫn hiển thị đúng tên/icon/màu và vẫn sửa được số tiền/ghi chú.
5. **Đính kèm ảnh (`US3/AC2-3`)**:
   - Trên **Web (Chrome)**: bấm đính kèm ảnh → không crash, cho chọn ảnh từ máy và xem trước; lưu và mở chi tiết xem lại được.
   - Trên **Android**: thử chụp bằng camera hoặc chọn từ thư viện; từ chối quyền → hiện thông báo thân thiện, không crash.
6. **Tìm kiếm không dấu & lọc đa điều kiện (`US4/AC1-5`)**:
   - Tìm `"ca phe"` / `"CÀ PHÊ"` / `"an uong"` → khớp đúng ghi chú/tên danh mục có dấu.
   - Kết hợp lọc: `Tháng này` + `Chi` + chọn ví + chọn danh mục + khoảng số tiền → hiện chip từng bộ lọc, tổng Thu/Chi và số giao dịch khớp.
   - Lọc theo ví `A` thấy cả chuyển khoản đi/đến liên quan `A`; lọc theo danh mục loại trừ chuyển khoản.
   - Bỏ từng chip → kết quả cập nhật; bấm **Xóa tất cả** → quay về đầy đủ.
   - Tìm từ khóa không tồn tại → hiện `"Không có kết quả phù hợp"` kèm nút **Xóa bộ lọc**.
7. **Đa nền tảng, Light/Dark & Offline (`US5`)**:
   - Chuyển Light/Dark mode, thu hẹp `< 600dp` và mở rộng `> 1024dp` → không tràn chữ, không che số tiền.
   - Tắt mạng và reload trang → dữ liệu vẫn còn nguyên.

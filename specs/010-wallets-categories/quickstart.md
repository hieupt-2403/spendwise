# Quickstart & Manual Validation Guide: `010-wallets-categories`

**Prerequisites**: Đã hoàn tất bước triển khai theo `plan.md` và `tasks.md`.

## 1. Lệnh kiểm tra tự động

```powershell
# 1. Cài đặt dependencies & sinh mã Drift (sau khi cập nhật DAO / seed)
flutter pub get
dart run build_runner build --delete-conflicting-outputs

# 2. Phân tích tĩnh (bắt buộc 0 lỗi)
flutter analyze

# 3. Chạy unit test & widget test
flutter test

# 4. Build kiểm chứng Web
flutter build web
```

## 2. Chạy ứng dụng

```powershell
# Web (Chrome) — kiểm tra offline/Guest & responsive Desktop/Tablet
flutter run -d chrome

# Android Emulator
flutter run -d android
```

## 3. Kịch bản kiểm tra thủ công (khớp `spec.md`)

1. **Truy cập từ Cài đặt**:
   - Mở tab **Cài đặt** → kiểm tra thấy 2 mục **Quản lý ví** (`/wallets`) và **Danh mục thu/chi** (`/categories`); 5 tab điều hướng gốc không thay đổi.
2. **Trạng thái rỗng & tạo ví đầu tiên (`US1-AS1, AS2, AS5`)**:
   - Mở `/wallets` khi chưa có ví → thấy `AppEmptyState` kèm nút **Tạo ví đầu tiên**.
   - Bấm tạo ví: để trống số dư ban đầu → lưu thành công với `0 ₫`.
   - Thử nhập số dư âm (`-500.000`) → bị từ chối kèm thông báo lỗi tiếng Việt.
   - Tạo ví `"Ví tiền mặt"` (`Tiền mặt`, `1.000.000 ₫`) → Tổng tài sản hiện `1.000.000 ₫`.
3. **Validation trùng tên & độ dài (`FR-002`, `FR-009`, `FR-012`, `FR-014`)**:
   - Tạo ví thứ hai `"  ví tiền mặt  "` → bị từ chối.
   - Nhập tên ví `> 30` ký tự hoặc tên danh mục `> 24` ký tự → bị chặn.
   - Tạo đủ `20` ví đang hoạt động → nút tạo ví mới và khôi phục ví đã lưu trữ bị chặn kèm thông báo rõ lý do.
4. **Kéo thả sắp xếp (`US3-AS5`)**:
   - Tạo 3 ví (`A`, `B`, `C`), kéo thả `C` lên đầu (cả trên Android cảm ứng và Web bằng chuột), tải lại app/F5 → thứ tự vẫn là `C`, `A`, `B`.
5. **Lưu trữ, khôi phục, khóa đổi loại & chặn xóa (`US3-AS1..4`, `FR-003`, `FR-008`)**:
   - Lưu trữ một ví có số dư `500.000 ₫` → ví ẩn khỏi danh sách chính, Tổng tài sản giảm `500.000 ₫`.
   - Mở mục **Đã lưu trữ** → bấm **Khôi phục** → ví quay lại và Tổng tài sản cộng lại `500.000 ₫`.
   - Với ví đã có giao dịch (tạo qua test seed hoặc sau khi `011` hoàn thành): mở Sửa ví thấy ô loại ví bị khóa; bấm **Xóa ví** bị chặn và gợi ý chuyển sang **Lưu trữ**.
   - Với ví chưa có giao dịch: bấm **Xóa ví** → xác nhận qua `AppDialog` → xóa mềm thành công.
6. **Quản lý danh mục (`US2`)**:
   - Mở `/categories` → thấy 2 tab **Chi** và **Thu**, có **11 danh mục mặc định** (mỗi tab đều có `"Khác"`).
   - Danh mục `"Khác"` ở cả hai tab không cho ẩn, không cho xóa, không cho đổi loại.
   - Danh mục mặc định khác (ví dụ `"Ăn uống"`) cho phép **Ẩn** → xuất hiện trong **Đã lưu trữ** → **Khôi phục** được; không có nút xóa.
   - Tạo danh mục tùy chỉnh trùng tên `"  ăn uống  "` trong tab **Chi** → bị từ chối; tạo `"Quà tặng"` ở cả **Chi** và **Thu** → hợp lệ.
7. **Đa nền tảng & Light/Dark mode (`US4`)**:
   - Chuyển đổi Light / Dark mode trong Cài đặt → kiểm tra `/wallets`, `/categories`, form tạo/sửa, `IconPicker`, `ColorPicker` không hardcode màu, không tràn chữ, vùng chạm `>= 48dp`.
   - Thu hẹp cửa sổ Chrome `< 600dp` và mở rộng `> 1024dp` → nội dung căn giữa đúng `maxFormWidth` / `maxContentWidth`.
   - Ngắt mạng (offline) ở chế độ Guest và tải lại trang → mọi dữ liệu ví/danh mục vẫn giữ nguyên.

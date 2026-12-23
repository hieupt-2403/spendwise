# Quickstart & Manual Validation Guide: `020-dashboard-analytics`

**Prerequisites**:
- Nhánh `010-wallets-categories` và `011-transactions-search-filter` đã tích hợp sẵn trong nhánh hiện tại.
- Đã cài package duy nhất được duyệt: `flutter pub add fl_chart`.
- Không thay đổi schema Drift, không cần chạy lại `build_runner`.

## 1. Lệnh kiểm tra tự động

```powershell
flutter pub get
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

1. **Dashboard Tổng quan & Ví (`US1/AC1-2, AC4`)**:
   - Tạo 2 ví active (`Tiền mặt` `1.000.000 ₫`, `Ngân hàng` `4.000.000 ₫`) và 1 ví đã lưu trữ (`500.000 ₫`).
   - Thêm Thu `10.000.000 ₫`, Chi `3.500.000 ₫` và Chuyển khoản nội bộ `2.000.000 ₫` trong tháng hiện tại.
   - Mở tab **Tổng quan** → kiểm chứng: Tổng số dư = `11.500.000 ₫` (không cộng ví đã lưu trữ), Thu tháng = `+10.000.000 ₫`, Chi tháng = `-3.500.000 ₫`, Chênh lệch = `+6.500.000 ₫`.
   - Bấm nút mắt ẩn số dư → toàn bộ số tiền trên card Tổng số dư, KPI và Thẻ các ví chuyển thành `•••••• ₫`; bấm lại → hiện đầy đủ.
2. **Nhập nhanh & Giao dịch gần đây (`US1/AC3, AC5`)**:
   - Đảm bảo có > 10 giao dịch → tab Tổng quan hiển thị đúng **7 giao dịch gần đây** kèm nút `"Xem tất cả"`.
   - Bấm nút nhập nhanh → tạo thêm 1 khoản Chi → quay lại Tổng quan thấy Tổng số dư, Chi tháng, Chênh lệch và Giao dịch gần đây tự cập nhật.
   - Chạm 1 giao dịch gần đây → mở đúng màn Chi tiết giao dịch (`/transactions/:id`).
   - Bấm `"Xem tất cả"` → chuyển sang tab Giao dịch (`/transactions`).
3. **Kỳ thời gian & Pie chart Chi/Thu (`US2/AC1-7`)**:
   - Mở tab **Thống kê** → mặc định kỳ `Tháng` hiện tại, chế độ `Chi`, nút **Kỳ sau** bị khóa.
   - Chuyển đổi `Tuần` / `Tháng` / `Năm`, bấm **Kỳ trước** → nhãn kỳ thay đổi và nút **Kỳ sau** mở khóa.
   - Tạo > 6 danh mục Chi trong kỳ → Pie chart vẽ Top 5 lát riêng + 1 lát `"Khác (N danh mục)"`, chú giải bên dưới vẫn hiển thị đầy đủ tất cả danh mục.
   - Chạm vào 1 lát cắt hoặc dòng chú giải → lát nổi bật và hiển thị số tiền VND nguyên + `%`.
   - Chuyển toggle từ **Chi** sang **Thu** → Pie chart hiển thị đúng cơ cấu thu nhập (không lẫn chuyển khoản).
   - Lưu trữ 1 danh mục đã có giao dịch → quay lại Thống kê vẫn thấy đúng tên & màu danh mục đó.
4. **Bar chart, Line chart & Top 5 (`US3/AC1-6`)**:
   - Chọn `Tuần` có giao dịch rải rác 2 ngày → Bar & Line chart hiển thị đủ 7 mốc `T2`–`CN`, ngày trống = `0`.
   - Chọn `Tháng` → Bar chart gom theo tuần, Line chart theo ngày.
   - Chọn `Năm` → cả hai hiển thị đủ 12 mốc `T1`–`T12`.
   - Chạm (Android) / hover (Web) cột/điểm → tooltip hiện nhãn mốc, Thu và Chi đầy đủ `1.250.000 ₫`.
   - Tạo 1 chuyển khoản lớn hơn mọi khoản Chi → xác nhận chuyển khoản không lọt vào **Top 5 khoản chi lớn nhất**; chạm 1 dòng Top 5 mở đúng màn Chi tiết giao dịch.
5. **Trạng thái rỗng, Light/Dark, Responsive & Offline (`US1/AC6`, `US4`)**:
   - Chuyển sang kỳ không có dữ liệu → hiện empty state rõ ràng, không crash hay trục `NaN`.
   - Chuyển **Light / Dark mode** → màu nền, chữ, lưới biểu đồ, palette 12 màu đều rõ nét tương phản.
   - Kiểm tra độ rộng `< 600dp` (1 cột dọc, không tràn ngang), `600–1024dp` và `> 1024dp` (lưới nhiều cột, căn giữa `maxWidth = 1120dp`).
   - Tắt mạng và reload trang trên Chrome → hoạt động đầy đủ ở chế độ Guest/offline.

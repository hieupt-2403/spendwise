# Quickstart & Manual Validation Guide: `021-budgets-saving-goals`

## 1. Lệnh kiểm tra tự động
```powershell
flutter analyze
flutter test
flutter build web
```

## 2. Kịch bản kiểm tra thủ công
1. **Ngân sách & cảnh báo `80% / 100%`**:
   - Mở tab **Ngân sách** → tạo ngân sách `1.000.000 ₫` cho `Ăn uống`.
   - Thử tạo trùng ngân sách `Ăn uống` cùng tháng → bị chặn kèm thông báo.
   - Thêm Chi `700.000 ₫` → thanh màu `primary` (`70%`). Thêm `150.000 ₫` → đổi sang `warning` (`85%`). Thêm `200.000 ₫` → đổi sang `danger` (`105%`, `"Vượt 50.000 ₫"`).
   - Chuyển sang tháng trước / tháng sau (kể cả biên `12/2026 ↔ 01/2027`).
2. **Mục tiêu tiết kiệm & nạp tiền**:
   - Chuyển sang phân mục **Mục tiêu tiết kiệm** → tạo `"Mua laptop"` `20.000.000 ₫` (chọn icon/màu).
   - Mở chi tiết mục tiêu → nạp `15.000.000 ₫` (`75%`) → nạp thêm `5.000.000 ₫` → tự động `"Đã hoàn thành"` (`100%`).
   - Xóa mềm khoản nạp `5.000.000 ₫` → tiến độ quay về `75%`, bỏ trạng thái hoàn thành.
3. **Light/Dark, Responsive & Offline**:
   - Kiểm tra `< 600dp` (1 cột) và `> 1024dp` (2 cột căn giữa `maxWidth = 1120dp`), Light/Dark mode, tắt mạng và tải lại.

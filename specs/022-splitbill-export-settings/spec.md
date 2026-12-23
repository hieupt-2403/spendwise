# Feature Specification: Chia tiền nhóm, Xuất CSV & Cài đặt

**Spec Directory**: `specs/022-splitbill-export-settings` | **Created**: 2026-12-23 | **Status**: Clarified & Ready

## Clarifications (Session 2026-12-23)
- **Chia tiền**: Hỗ trợ **chia đều** (tự phân bổ số dư VND `1–n` vào những người đầu tiên để tổng `share_amount` luôn bằng đúng `total_amount`) và cho phép sửa tên/số tiền từng người (kiểm tra tổng phần chia = `total_amount`).
- **Xuất dữ liệu**: Xuất file **CSV chuẩn UTF-8 BOM** (mở đúng tiếng Việt trong Excel), không thêm package mới. Trên Android/IO lưu vào thư mục tài liệu qua `path_provider`; trên Web dùng fallback an toàn (sao chép nội dung CSV vào clipboard kèm thông báo thân thiện, không crash).
- **Truy cập từ Cài đặt**: Thêm 2 mục rõ ràng trong tab **Cài đặt (`/settings`)**: **Chia tiền nhóm** (`/split-bills`) và **Xuất dữ liệu CSV** (`/export`).

## User Stories
- **US1 (P1) — Chia tiền nhóm**: Tạo hóa đơn (tên, tổng tiền VND, ngày, ghi chú, danh sách thành viên >= 2 người), tự chia đều hoặc tùy chỉnh phần chia, đánh dấu từng người đã trả / chưa trả (`is_paid`), xem tổng đã thu / còn thiếu, xóa mềm hóa đơn.
- **US2 (P1) — Xuất CSV**: Xuất toàn bộ giao dịch (hoặc theo tháng hiện tại / khoảng ngày) ra định dạng CSV chuẩn UTF-8 BOM, hiển thị rõ số dòng sẽ xuất, phản hồi thành công/lỗi thân thiện trên cả Android và Web.
- **US3 (P2) — Tích hợp Cài đặt & Đa nền tảng**: Truy cập nhanh từ `/settings`, hỗ trợ Light/Dark, responsive Mobile/Web, offline & Guest.

## Constraints
- Không thêm package mới vào `pubspec.yaml`.
- Không đổi `schemaVersion = 1` (tận dụng bảng `split_bills` & `split_bill_participants` sẵn có).

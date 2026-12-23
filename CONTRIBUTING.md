# Hướng dẫn Đóng góp — SpendWise

Mọi thành viên tham gia phát triển SpendWise bắt buộc tuân thủ [Hiến pháp Dự án](.specify/memory/constitution.md).

## 1. Quy ước Commit (Conventional Commits)

Sử dụng tiền tố chuẩn cho mọi commit message:

- `feat: ...` — Thêm tính năng mới
- `fix: ...` — Sửa lỗi
- `chore: ...` — Công việc bảo trì, cấu hình, sinh mã
- `docs: ...` — Cập nhật tài liệu, đặc tả Spec Kit
- `test: ...` — Bổ sung hoặc cập nhật test

Ví dụ: `feat: implement wallet balance calculation in WalletsDao`

## 2. Quy trình Nhánh & Pull Request

1. Tạo nhánh mới từ `dev`: `feat/<tên>-<mô-tả-ngắn>` (ví dụ: `feat/hieu-wallet-crud`). Tuyệt đối **không** push thẳng lên `main`.
2. Đảm bảo tính năng mới có đặc tả nằm đúng dải số `specs/` của bạn:
   - Dương: `001 – 009`
   - Hiếu: `010 – 019`
   - Kiên: `020 – 029`
3. Trước khi mở PR vào `dev`, chạy sạch:
   - `flutter analyze` (0 issues)
   - `flutter test` (100% pass)
   - Kiểm thử trực tiếp trên **Android** và **Web (Chrome)**, cả **Light mode** và **Dark mode**.
4. Điền đầy đủ mẫu PR (`.github/pull_request_template.md`) gồm tóm tắt 3–5 dòng và checklist Definition of Done, gửi Team Lead review.

## 3. Trách nhiệm Cá nhân

> **Mỗi người phải đọc hiểu đầy đủ State, Model và UI của phần code mình commit** (kể cả code có AI hỗ trợ sinh). Tuyệt đối không commit mã nguồn chưa hiểu rõ, key/secret thật, `print()` debug hay `TODO` treo.

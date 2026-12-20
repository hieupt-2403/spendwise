## Tóm tắt thay đổi (3–5 dòng)
- 
- 
- 

## Spec liên quan
- Đường dẫn spec: `specs/0xx-<tên-feature>/spec.md`
- Thành viên thực hiện: (Dương / Hiếu / Kiên)

## Definition of Done (Kiểm chứng trước khi merge vào `dev`)
- [ ] `flutter analyze` sạch lỗi (0 issues)
- [ ] `flutter test` pass toàn bộ unit & widget test liên quan
- [ ] Đã chạy kiểm thử trên **Android** và **Web (Chrome)**, không crash
- [ ] Đã kiểm tra **Light mode**, **Dark mode** và layout responsive (`< 600dp` và `>= 600dp`)
- [ ] Có đủ trạng thái `loading`, `empty`, `error` thân thiện với người dùng (không lộ raw exception)
- [ ] Không hardcode màu, `fontSize`, `spacing` hay style riêng trong `lib/features/` (tuân thủ `MASTER.md`)
- [ ] Không tự ý thêm package vào `pubspec.yaml` khi chưa được Team Lead duyệt
- [ ] Không commit key/secret hoặc tệp `.env`
- [ ] Đã tự đọc hiểu State, Model, UI của toàn bộ code mình commit
- [ ] Đã cập nhật trạng thái thẻ công việc trên Trello

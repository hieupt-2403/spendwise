<!--
Sync Impact Report:
- Version change: template (uninitialized) → 1.0.0
- Modified principles: Initial ratification (Principles I–VII created)
- Added sections: Nguyên tắc Cốt lõi (I–VII), Cổng Kiểm chứng Trước PR, Tài liệu Tham chiếu & Ngoại lệ, Quản trị
- Removed sections: None (template placeholders replaced)
- Follow-up TODOs: None
-->

# Hiến pháp Dự án SpendWise

## Nguyên tắc Cốt lõi

### I. Kiến trúc & Stack

- Ứng dụng SpendWise BẮT BUỘC phát triển bằng Flutter (Dart) chạy trên hai nền tảng Android và Web, tổ chức mã nguồn theo kiến trúc feature-first: `lib/core`, `lib/shared`, `lib/features/<feature>/{data,domain,presentation}`.
- State management BẮT BUỘC sử dụng Riverpod; Routing BẮT BUỘC sử dụng `go_router`. CẤM sử dụng bất kỳ thư viện state management hoặc routing nào khác.
- Cơ sở dữ liệu cục bộ BẮT BUỘC sử dụng Drift (SQLite) làm nguồn dữ liệu chính theo mô hình offline-first. Backend, xác thực và đồng bộ dữ liệu sử dụng Supabase; tính năng AI sử dụng Gemini API.
- API key và secret CHỈ ĐƯỢC phép nạp qua tệp `.env` hoặc cờ `--dart-define` khi build/run; TUYỆT ĐỐI CẤM hardcode hoặc commit key/secret lên Git.
- **Lý do & Kiểm chứng**: Tách lớp rõ ràng giúp 3 thành viên làm việc song song ít xung đột và bảo vệ thông tin nhạy cảm. Kiểm chứng bằng cấu trúc thư mục `lib/`, `pubspec.yaml`, `.gitignore` và kiểm tra diff trước khi commit.

### II. UI Nhất quán

- Mọi giao diện BẮT BUỘC sử dụng `Theme`, `ColorScheme`, `TextTheme` và Shared Widgets được quy định trong `design-system/spendwise/MASTER.md`.
- CẤM hardcode mã màu, kích thước chữ (font size), khoảng cách (spacing) hoặc tự tạo style riêng lẻ bên trong thư mục `lib/features/`.
- Toàn bộ màn hình và component BẮT BUỘC hỗ trợ cả Light mode và Dark mode, đồng thời có layout responsive hoạt động ổn định trên màn hình Android (mobile) và Web (desktop/tablet).
- **Lý do & Kiểm chứng**: Đảm bảo trải nghiệm đồng nhất do AI và nhiều thành viên cùng phát triển. Kiểm chứng bằng review PR (không chứa literal style trong feature) và kiểm tra hiển thị trên cả Light/Dark mode lẫn hai kích thước khung hình Mobile và Web.

### III. Kiểm soát Dependency

- Thành viên KHÔNG ĐƯỢC tự ý thêm package mới vào `pubspec.yaml` khi chưa có sự đồng ý của Team Lead.
- CẤM cài đặt hai package có cùng chức năng trong dự án (ví dụ: hai thư viện HTTP, hai thư viện local storage, hai thư viện biểu đồ trùng vai trò).
- **Lý do & Kiểm chứng**: Tránh phình kích thước ứng dụng, xung đột phiên bản và phân mảnh kiến trúc. Kiểm chứng bằng diff của `pubspec.yaml` và xác nhận phê duyệt của Team Lead trên PR.

### IV. Đa nền tảng An toàn

- Mọi tính năng phụ thuộc phần cứng (Camera, Biometric, Local Notification, File system) BẮT BUỘC có cơ chế fallback an toàn khi chạy trên Web, KHÔNG ĐƯỢC văng lỗi chưa bắt hoặc gây crash ứng dụng.
- Mã truy cập tính năng phụ thuộc nền tảng BẮT BUỘC sử dụng conditional import hoặc kiểm tra `kIsWeb`, và PHẢI được đóng gói trong một lớp abstraction riêng (ví dụ trong `lib/core/`).
- **Lý do & Kiểm chứng**: Đảm bảo bản Web và Android dùng chung codebase mà không gãy luồng người dùng trên trình duyệt. Kiểm chứng bằng chạy thử các luồng phần cứng trên Web (Chrome) để xác nhận có thông báo/phương án thay thế hợp lệ và không phát sinh exception.

### V. Ổn định (Zero-Crash)

- Mọi tác vụ bất đồng bộ (gọi API, truy vấn DB, camera, AI) BẮT BUỘC có trạng thái loading rõ ràng, bọc trong `try/catch` và hiển thị thông báo lỗi thân thiện với người dùng (KHÔNG hiển thị raw exception hay stack trace).
- Mọi lời gọi AI (Gemini API) và mạng (Supabase/HTTP) BẮT BUỘC cấu hình timeout, cơ chế retry hợp lý và fallback khi thất bại.
- Lệnh `flutter analyze` BẮT BUỘC sạch lỗi (0 issues gây lỗi theo `analysis_options.yaml`) trước khi mở Pull Request.
- **Lý do & Kiểm chứng**: Bảo vệ trải nghiệm người dùng cuối khi mất mạng hoặc dịch vụ AI phản hồi chậm/sai định dạng. Kiểm chứng bằng kết quả `flutter analyze` và review xử lý lỗi/timeout/fallback ở tầng data và presentation.

### VI. Quy trình Nhóm

- Mô hình nhánh Git BẮT BUỘC tuân thủ: `main` (ổn định) <- `dev` (tích hợp) <- `feat/<tên>-*`. CẤM push trực tiếp lên `main`.
- Thư mục `specs/` BẮT BUỘC chia theo dải số cố định cho 3 thành viên: Dương `001-009`, Hiếu `010-019`, Kiên `020-029`; CẤM dùng trùng số giữa các thành viên hoặc các feature.
- Mỗi Pull Request BẮT BUỘC kèm bản tóm tắt 3–5 dòng mô tả thay đổi và PHẢI được Team Lead review, phê duyệt trước khi merge vào `dev`.
- Toàn bộ commit message BẮT BUỘC tuân thủ chuẩn Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`).
- Mỗi thành viên BẮT BUỘC đọc hiểu đầy đủ State, Model và UI của phần mã nguồn do mình commit (kể cả phần được AI hỗ trợ sinh mã).
- Mỗi lần hoàn thành một bước Spec Kit hoặc merge PR phải cập nhật `PROGRESS.md`.
- **Lý do & Kiểm chứng**: Giữ tiến độ nhóm 3 người dùng chung Spec Kit không giẫm chân nhau và kiểm soát chất lượng tích hợp. Kiểm chứng qua lịch sử commit, nhánh PR, số thứ tự thư mục `specs/` và phần mô tả/review trên PR.

### VII. Chất lượng Code

- Đặt tên tệp (`snake_case`), biến/hàm (`camelCase`) và lớp (`PascalCase`) BẮT BUỘC theo chuẩn Dart.
- Mỗi widget phức tạp BẮT BUỘC tách thành tệp hoặc widget riêng; CẤM để lại mã thừa (dead code, unused imports), `TODO` treo không rõ đầu mối hoặc lệnh `print()` debug trong code commit.
- BẮT BUỘC viết unit test cho các logic nghiệp vụ cốt lõi: tính toán số dư, kiểm tra/cập nhật ngân sách và phân tích (parse) kết quả trả về từ AI.
- **Lý do & Kiểm chứng**: Duy trì mã nguồn dễ đọc, dễ bảo trì và đảm bảo tính đúng đắn của số liệu tài chính. Kiểm chứng bằng `flutter analyze`, `flutter test` và kiểm tra diff loại bỏ `print()`/`TODO` treo.

## Cổng Kiểm chứng Trước PR

Trước khi mở PR vào `dev` hoặc đề nghị merge, tác giả BẮT BUỘC tự xác nhận toàn bộ các cổng kiểm tra sau:

| Nguyên tắc | Tiêu chí kiểm chứng bắt buộc |
| --- | --- |
| I. Kiến trúc & Stack | Đúng cấu trúc `lib/core`, `lib/shared`, `lib/features/<feature>/{data,domain,presentation}`; chỉ dùng Riverpod + `go_router` + Drift + Supabase + Gemini; không lộ key/secret trong diff |
| II. UI Nhất quán | Tuân thủ `design-system/spendwise/MASTER.md`; không hardcode màu/fontSize/spacing trong feature; kiểm tra Light/Dark mode và Mobile/Web |
| III. Kiểm soát Dependency | Không thay đổi `pubspec.yaml` nếu chưa có xác nhận của Team Lead; không trùng lặp chức năng package |
| IV. Đa nền tảng An toàn | Tính năng phần cứng tách qua abstraction + conditional import/`kIsWeb`; chạy thử Web không crash |
| V. Ổn định (Zero-Crash) | `flutter analyze` trả về sạch lỗi; các tác vụ async có loading, `try/catch`, timeout, retry và fallback |
| VI. Quy trình Nhóm | Nhánh `feat/<tên>-*`, commit Conventional Commits, đúng dải số `specs/`, PR có tóm tắt 3–5 dòng |
| VII. Chất lượng Code | Đúng chuẩn đặt tên Dart, không còn `print()`/`TODO` treo/code thừa; `flutter test` pass các test nghiệp vụ trọng yếu |

## Tài liệu Tham chiếu & Ngoại lệ

- Tài liệu thiết kế chuẩn giao diện: `design-system/spendwise/MASTER.md`.
- Đặc tả tính năng theo thành viên: `specs/001-*`..`009-*` (Dương), `specs/010-*`..`019-*` (Hiếu), `specs/020-*`..`029-*` (Kiên).
- Mọi ngoại lệ tạm thời (ví dụ: tạm hoãn fallback cho một tính năng phần cứng trong nhánh thử nghiệm) BẮT BUỘC được ghi rõ trong mô tả PR, được Team Lead đồng ý và không được phép merge vào `main` khi chưa khắc phục.

## Quản trị

- Hiến pháp này có hiệu lực cao nhất đối với mọi đặc tả (`spec.md`), kế hoạch (`plan.md`), danh sách tác vụ (`tasks.md`) và mã nguồn trong dự án SpendWise.
- **Quy trình sửa đổi**: Mọi đề xuất sửa đổi Hiến pháp BẮT BUỘC mở PR riêng với commit `docs: ...`, nêu rõ lý do thay đổi, tác động lên các feature hiện có và phải được Team Lead cùng đa số thành viên nhóm (tối thiểu 2/3 thành viên) phê duyệt.
- **Chính sách phiên bản (Semantic Versioning)**:
  - `MAJOR`: Xóa bỏ nguyên tắc hoặc thay đổi định nghĩa kiến trúc/quy trình không tương thích ngược.
  - `MINOR`: Thêm nguyên tắc mới hoặc mở rộng đáng kể quy định bắt buộc.
  - `PATCH`: Làm rõ câu chữ, sửa lỗi chính tả hoặc tinh chỉnh không làm thay đổi ngữ nghĩa ràng buộc.
- **Kiểm tra tuân thủ**: Team Lead và người review PR có trách nhiệm đối chiếu mọi PR vào `dev` với Cổng Kiểm chứng Trước PR; mọi vi phạm nguyên tắc bắt buộc PHẢI được yêu cầu chỉnh sửa trước khi merge.

**Version**: 1.0.0 | **Ratified**: 2026-12-20 | **Last Amended**: 2026-12-20

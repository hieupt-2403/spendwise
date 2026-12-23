# Quickstart & Validation Guide: `001-auth-cloud-sync`

**Feature**: Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây  
**Branch**: `feat/duong-auth-sync` | **Date**: 2026-12-23

## 1. Điều kiện tiên quyết (Prerequisites)

1. Đã chạy đồng bộ nhánh `dev` mới nhất (chứa `010-wallets-categories` và `011-transactions-search-filter`).
2. Cài đặt 2 package đã được Team Lead phê duyệt (thực hiện ở bước `/speckit-implement`):
   ```powershell
   flutter pub add supabase_flutter connectivity_plus
   ```
3. Chuẩn bị Supabase Project (nếu test online/cloud):
   - Chạy lần lượt trên Supabase SQL Editor hoặc CLI:
     1. `supabase/migrations/20261220000001_initial_schema.sql`
     2. `supabase/migrations/20261223000002_enable_realtime.sql`
     3. `supabase/seed.sql` (nạp 11 danh mục mặc định).
   - Trong **Authentication → Providers**: bật **Email** và **Google** (điền Client ID / Client Secret của Google Cloud OAuth).
   - Trong **Authentication → URL Configuration**, thêm đủ Redirect URLs:
     - Android: `io.spendwise.app://login-callback/`
     - Web dev/prod: `http://localhost` (hoặc URL kèm cổng cụ thể khi chạy `flutter run -d chrome --web-port=8080`).
4. Tạo tệp `.env` cục bộ từ `.env.example` (KHÔNG commit `.env` lên Git):
   ```dotenv
   SUPABASE_URL=https://your-project-id.supabase.co
   SUPABASE_ANON_KEY=your-supabase-anon-key
   GEMINI_API_KEY=
   ```

---

## 2. Lệnh kiểm tra tự động & Chạy ứng dụng

```powershell
# Kiểm tra và sinh mã Drift sau khi thêm ProfilesDao & SyncDao
flutter pub get
dart run build_runner build --delete-conflicting-outputs

# Phân tích tĩnh & chạy toàn bộ unit/widget tests
flutter analyze
flutter test

# Kiểm tra build 2 nền tảng
flutter build web
# Chạy bổ sung khi máy có sẵn Android SDK/toolchain (đồng thời kiểm tra hợp lệ XML của AndroidManifest.xml)
flutter build apk --debug

# Chạy ứng dụng KHÔNG có .env (kiểm tra chế độ Guest & fallback offline)
flutter run -d chrome
flutter run -d android

# Chạy ứng dụng CÓ .env (kiểm tra Auth + Cloud Sync đầy đủ)
flutter run -d chrome --dart-define-from-file=.env --web-port=8080
flutter run -d android --dart-define-from-file=.env
```

---

## 3. Kịch bản Kiểm thử Thủ công (E2E Validation Scenarios)

1. **Chế độ Guest ngay khi offline (`US1`)**:
   - Mở app lần đầu khi ngắt mạng → thấy màn hình chào mừng với 4 lựa chọn (`Đăng nhập`, `Đăng ký`, `Tiếp tục với Google`, `Dùng thử không cần tài khoản`).
   - Bấm `"Dùng thử không cần tài khoản"` → vào thẳng màn chính, danh mục mặc định sẵn sàng, tạo ví/giao dịch thành công.
   - Đóng và mở lại app → bỏ qua màn chào mừng, vào thẳng không gian chính.
   - Vào **Cài đặt** → thấy thẻ Guest (`"Dữ liệu chỉ lưu trên thiết bị này"`) kèm nút `Đăng nhập / Đăng ký`.

2. **Đăng ký, Đăng nhập Email/Password & Quên mật khẩu (`US2`)**:
   - Thử nhập email sai định dạng, mật khẩu `< 8` ký tự, mật khẩu xác nhận không khớp → thấy lỗi tiếng Việt ngay tại trường, không gửi request.
   - Đăng ký tài khoản hợp lệ → vào thẳng màn chính (hoặc chuyển tới màn chờ xác minh email kèm nút `"Gửi lại email xác minh"` nếu Supabase bật Confirm Email).
   - Bấm `"Quên mật khẩu"` → gửi email khôi phục, thấy thông báo xác nhận rõ ràng.
   - Đóng app, ngắt mạng, mở lại app → phiên vẫn giữ, vào thẳng màn chính.

3. **Google OAuth trên Android & Web và Xử lý Hủy (`US3`)**:
   - Trên **Web** và **Android**, bấm `"Tiếp tục với Google"` → đăng nhập tài khoản Google → tự tạo `profiles` và vào màn chính.
   - Thử bấm `"Tiếp tục với Google"` rồi đóng/hủy giữa chừng → trạng thái loading tắt ngay, không treo UI, hiển thị thông báo nhẹ nhàng bằng tiếng Việt.

4. **Nâng cấp từ Guest lên Tài khoản & Hợp nhất Dữ liệu (`US4`)**:
   - Ở chế độ Guest, tạo 1 ví, 1 danh mục riêng và 2 giao dịch.
   - Vào **Cài đặt** → nâng cấp bằng cách đăng ký tài khoản mới (hoặc đăng nhập tài khoản đã có sẵn dữ liệu trên cloud).
   - Kiểm tra dữ liệu Guest cũ vẫn còn nguyên, được gán quyền sở hữu tài khoản và đẩy lên Supabase, đồng thời dữ liệu cloud cũ được kéo về hợp nhất với **0** danh mục mặc định bị nhân bản.

5. **Đồng bộ Hai chiều & Thời gian thực Android ↔ Web (`US5 - Online`)**:
   - Đăng nhập cùng 1 tài khoản trên Android và Web (Chrome).
   - Thêm/sửa/xóa ví và giao dịch trên Android → bản ghi tự động xuất hiện/cập nhật/biến mất trên Web trong `< 5 giây` không cần reload.

6. **Đồng bộ Ngoại tuyến, Reconnect & LWW (`US5 - Offline`)**:
   - Ngắt mạng trên Android, tạo mới và sửa giao dịch → Cài đặt hiển thị trạng thái `Ngoại tuyến / Đang chờ đồng bộ (kèm số mục chờ)`.
   - Sửa cùng một giao dịch đó trên Web (mới hơn) và trên Android (cũ hơn) khi offline, rồi bật mạng lại trên Android.
   - Trong `< 15 giây`, thay đổi được đồng bộ xong, hai thiết bị hội tụ về bản cập nhật có dấu thời gian mới hơn (LWW), không trùng bản ghi.

7. **Quản lý Hồ sơ & Đăng xuất An toàn (`US6`)**:
   - Vào **Cài đặt** đổi tên hiển thị → kiểm tra tên mới tự đồng bộ sang thiết bị thứ 2.
   - Ngắt mạng, tạo 1 thay đổi chưa đồng bộ → nhấn **Đăng xuất** → xuất hiện hộp thoại cảnh báo nêu rõ số lượng thay đổi chưa đồng bộ với 3 nút (`Đồng bộ ngay rồi đăng xuất`, `Hủy`, `Đăng xuất và bỏ thay đổi chưa đồng bộ`).
   - Hoàn tất đăng xuất → dữ liệu tài khoản cũ biến mất hoàn toàn khỏi thiết bị (vẫn giữ 11 danh mục mặc định và Light/Dark theme); đăng nhập tài khoản B không thấy dữ liệu của tài khoản A.

8. **Fallback thiếu `.env`, Light/Dark & Responsive (`Edge Cases`)**:
   - Chạy app không truyền `--dart-define` → vào Guest và sử dụng cục bộ bình thường; Cài đặt và các nút Cloud hiển thị trạng thái chưa cấu hình thân thiện, không crash trên cả Android & Web ở cả Light và Dark mode.

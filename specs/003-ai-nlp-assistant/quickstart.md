# Quickstart Kiểm thử Thủ công: `003-ai-nlp-assistant`

## Chuẩn bị
- Chạy bản build có key (nếu test Gemini thật):
  `flutter run -d chrome --dart-define-from-file=.env`
- Chạy bản không key (test fallback offline/no-key):
  `flutter run -d chrome`

## Kịch bản kiểm thử

1. **NLP Nhập nhanh đa khoản (Online & Offline/No-Key Fallback)**
   - Mở từ nút **Nhập AI** trên Dashboard hoặc tab Giao dịch -> vào `/ai-assistant?tab=nlp`.
   - Nhập: `"Sáng ăn phở 45k, đổ xăng 80k, chiều nhận lương 12tr"` -> bấm phân tích.
   - Xác nhận hiện 3 bản nháp (`aiDraft`), mở sửa 1 khoản (đổi ví/danh mục/số tiền), bỏ chọn 1 khoản nếu muốn, bấm **Lưu đã chọn**.
   - Kiểm tra tab Giao dịch có bản ghi mới (`source = nlp`) và số dư ví cập nhật đúng.
   - Lặp lại khi tắt mạng hoặc chạy không `.env`: xác nhận parser cục bộ vẫn tách đúng kèm thông báo thân thiện, không crash.

2. **Chuyển khoản & Edge Cases**
   - Nhập `"Chuyển khoản 500k từ Tiền mặt sang Techcombank"`: xác nhận draft có `type = transfer`, ví nguồn != ví đích.
   - Nhập câu rỗng hoặc `"Hôm nay trời đẹp"`: xác nhận hiện hướng dẫn mẫu tiếng Việt, không lỗi đỏ.

3. **Giọng nói an toàn đa nền tảng**
   - Bấm nút micro trên Chrome Web và Android -> xác nhận hiển thị hướng dẫn dùng micro bàn phím/OS dictation thân thiện, không crash hay exception.

4. **Chatbot Trợ lý Tài chính & Bền vững dữ liệu**
   - Chuyển tab **Hỏi đáp** (`/ai-assistant?tab=chat`).
   - Bấm 1 chip gợi ý nhanh (ví dụ `"Tháng này tôi chi nhiều nhất vào đâu?"`) và gửi thêm 1 câu hỏi tự do.
   - Reload/tải lại trang -> xác nhận lịch sử tin nhắn `ai_chat_messages` vẫn giữ nguyên theo thứ tự thời gian.
   - Bấm xóa lịch sử -> xác nhận hộp thoại `AppDialog` -> danh sách trở về trạng thái trống kèm chip gợi ý.

5. **Phân tích Thói quen Chi tiêu**
   - Chuyển tab **Phân tích** (`/ai-assistant?tab=insights`).
   - Xác nhận hiển thị chỉ số thu/chi thực tế + báo cáo điểm nổi bật/cảnh báo/gợi ý tiết kiệm (cả khi có Gemini lẫn offline fallback) và bấm **Làm mới**.

6. **Light/Dark, Responsive & Cloud Sync (`ai_chat_messages`)**
   - Kiểm tra Light/Dark mode và hai khung kích thước Mobile (`< 600dp`) + Desktop Web (`>= 1024dp`): không tràn chữ, không gãy layout.
   - Nếu đã cấu hình Supabase `.env`, đăng nhập và xác nhận tin nhắn mới trong `ai_chat_messages` đồng bộ lên Supabase khi chạy sync.

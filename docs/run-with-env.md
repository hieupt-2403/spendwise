# Hướng dẫn Chạy SpendWise với Biến Môi trường

> **CẢNH BÁO BẢO MẬT**: Tuyệt đối **KHÔNG** commit tệp `.env`, API key hoặc secret thật lên Git dưới bất kỳ hình thức nào. Mọi khóa chỉ được truyền lúc chạy/build thông qua `--dart-define` hoặc `--dart-define-from-file=.env`.

## 1. Chuẩn bị tệp `.env` cục bộ

Sao chép mẫu cấu hình từ `.env.example`:

```bash
cp .env.example .env
```

Sau đó điền các giá trị thật vào `.env` (tệp `.env` đã được khai báo trong `.gitignore`):

```dotenv
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-supabase-anon-key
GEMINI_API_KEY=your-gemini-api-key
```

> Nếu chưa nạp biến môi trường, ứng dụng vẫn khởi chạy bình thường ở chế độ offline và hiển thị trạng thái **"Chưa cấu hình"** tại màn hình **Cài đặt**.

## 2. Chạy trên Web (Chrome)

### Cách 1: Truyền trực tiếp từng cờ `--dart-define`

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://your-project-id.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-supabase-anon-key \
  --dart-define=GEMINI_API_KEY=your-gemini-api-key
```

### Cách 2: Nạp từ tệp `.env` (khuyên dùng)

```bash
flutter run -d chrome --dart-define-from-file=.env
```

## 3. Chạy trên Android (Emulator / Thiết bị thật)

### Truyền trực tiếp `--dart-define`

```bash
flutter run -d android \
  --dart-define=SUPABASE_URL=https://your-project-id.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-supabase-anon-key \
  --dart-define=GEMINI_API_KEY=your-gemini-api-key
```

### Hoặc nạp từ tệp `.env`

```bash
flutter run -d android --dart-define-from-file=.env
```

## 4. Build bản phát hành

```bash
# Build Web
flutter build web --dart-define-from-file=.env

# Build Android APK
flutter build apk --dart-define-from-file=.env
```

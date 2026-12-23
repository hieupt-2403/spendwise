# Implementation Plan: Quản lý Giao dịch Thu/Chi/Chuyển khoản & Tìm kiếm, Lọc

**Branch**: `feat/hieu-transactions-search-filter` | **Date**: 2026-12-23 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/011-transactions-search-filter/spec.md`

## Summary

Triển khai tính năng **Quản lý Giao dịch Thu / Chi / Chuyển khoản và Tìm kiếm, Lọc** (dải số `011` của Hiếu) trên nền tảng Android và Web theo mô hình offline-first. Tái sử dụng hoàn toàn bảng Drift `transactions`/`app_settings`, `Theme`/`MASTER.md`, `Shared Widgets`, `Result<T>`, `CameraService` và các public provider của module `010`. Tích hợp 2 package đã được Team Lead duyệt (`image_picker`, `path_provider`) cho ảnh hóa đơn (nén `maxWidth: 1280, imageQuality: 80`; mobile lưu file, Web lưu data URI giới hạn `1.5 MB`). Cung cấp đầy đủ API/Provider tổng hợp (`periodSummaryProvider`, `categoryExpenseTotalsProvider`, `categoryExpenseTotalProvider`, `cashFlowBucketsProvider`, `topExpensesProvider`, `recentTransactionsProvider`) để module `020`/`021`/`022` của Kiên dùng thẳng mà không phải sửa code của `011`.

## Technical Context

**Language/Version**: Dart `^3.14.0` / Flutter (Material 3, `material_ui: ^1.1.0`)

**Primary Dependencies**:
- Đã có: `flutter_riverpod`, `go_router`, `drift`, `drift_flutter`, `google_fonts`, `intl`, `equatable`
- **Đã được Team Lead duyệt (sẽ thêm ở bước implement)**: `image_picker`, `path_provider`
- **KHÔNG thêm package nào khác** (không `rxdart`, không `diacritic`, không `flutter_image_compress`).

**Storage**: Drift (`transactions`, `app_settings`, `schemaVersion = 1` — không đổi schema, không sửa migration Supabase). Ảnh hóa đơn: file cục bộ qua `path_provider` trên Android, data URI (`<= 1.5 MB`) trên Web.

**Testing**: `flutter test` — unit test cho `VietnameseTextNormalizer`, hàm gom nhóm/tổng hợp, `DriftTransactionRepository` (in-memory DB gồm test `2.000` giao dịch), và widget test cho `TransactionsScreen`, `TransactionFormScreen`, `TransactionDetailScreen`.

**Target Platform**: Android và Web (Chrome). Tích hợp fallback an toàn trên Web cho camera.

**Project Type**: Flutter multi-platform app (feature-first architecture).

**Performance Goals**: Cuộn mượt với `2.000+` giao dịch (`pageSize = 30`), tìm kiếm tiếng Việt không dấu `debounce 300ms` phản hồi `< 1s`, tổng hợp thu/chi chạy tách biệt khỏi slice trang hiện tại.

**Constraints**: VND số nguyên (`1..999_999_999_999`), không chọn ngày tương lai quá hôm nay, ghi chú `<= 200` ký tự, khóa loại khi sửa, chuyển khoản không tính thu/chi và cho ví nguồn xuống số dư âm, bộ lọc không lưu giữa các lần mở app.

**Scale/Scope**: 1 feature module (`lib/features/transactions/`), 1 utility (`vietnamese_text_normalizer.dart`), nâng cấp `CameraService` (`lib/core/platform/`), 3 shared widgets mới (`amount_quick_add_bar.dart`, `filter_chip_bar.dart`, `entity_picker_bottom_sheet.dart`), mở rộng `TransactionsDao`, 3 routes mới (`/transactions/new`, `/transactions/:id`, `/transactions/:id/edit`).

## Constitution Check

*GATE: Evaluated before Phase 0 research and re-checked after Phase 1 design.*

| Nguyên tắc | Đánh giá | Ghi chú |
| --- | --- | --- |
| I. Kiến trúc & Stack | **PASS** | Feature-first `lib/features/transactions/{data,domain,presentation}`, tái sử dụng `010`, chỉ dùng Riverpod + `go_router` + Drift. |
| II. UI Nhất quán | **PASS** | Tái sử dụng `TransactionTile`, `AppAmountField`, `AppCard`, `AppButton`, `AppEmptyState`, `AppLoading`, `AppErrorView`, `AppDialog`, `AppSnackbar` và token `MASTER.md`. |
| III. Kiểm soát Dependency | **PASS** | Chỉ thêm đúng 2 package đã được Team Lead duyệt (`image_picker`, `path_provider`). Không cài gói trùng chức năng. |
| IV. Đa nền tảng An toàn | **PASS** | `CameraService` dùng `kIsWeb`/conditional import; trên Web/không camera fallback an toàn sang chọn ảnh từ máy, giới hạn `1.5 MB`, không crash. |
| V. Ổn định (Zero-Crash) | **PASS** | Mọi thao tác async/camera trả `Result<T>`, bọc `try/catch` + `ErrorMapper`; mọi màn hình đủ `loading`/`empty`/`error`. |
| VI. Quy trình Nhóm | **PASS** | Đúng dải số `specs/011-transactions-search-filter` (Hiếu), giữ nhánh `feat/hieu-transactions-search-filter`. |
| VII. Chất lượng Code | **PASS** | Tách file rõ ràng, viết unit/widget test cho tính toán tổng hợp, chuẩn hóa tiếng Việt và CRUD/filter. |

**Kết quả Constitution Check**: **0 vi phạm**.

## Đề xuất cần Team Lead duyệt

- **Package ngoài danh sách đã duyệt (`image_picker`, `path_provider`)**: **Không có.**

## Project Structure

### Documentation (this feature)

```text
specs/011-transactions-search-filter/
├── spec.md                                 # Đặc tả đã clarify (5/5)
├── checklists/
│   └── requirements.md                     # Checklist 16/16 pass
├── plan.md                                 # Tệp này
├── research.md                             # Chiến lược tìm kiếm không dấu, phân trang, ảnh Web/Mobile
├── data-model.md                           # Domain models, TransactionFilter, aggregation models
├── quickstart.md                           # Hướng dẫn kiểm tra tự động & thủ công
└── contracts/
    └── transactions_contracts.md           # Contracts CRUD + Reporting/Analytics cho 020/021/022
```

### Source Code (dự kiến tạo / chỉnh sửa ở bước `/speckit-implement`)

```text
lib/
├── core/
│   ├── utils/
│   │   └── vietnamese_text_normalizer.dart # [MỚI] Chuẩn hóa bỏ dấu tiếng Việt (kể cả đ/Đ)
│   ├── database/
│   │   └── daos/
│   │       └── transactions_dao.dart       # [SỬA] Bổ sung truy vấn lọc SQL, LIMIT/OFFSET, getById, watchByRange
│   ├── platform/
│   │   ├── camera_service.dart             # [SỬA] Mở rộng interface CameraService (pickImage, save/deleteReceiptImage)
│   │   ├── camera_service_impl.dart        # [MỚI] Implementation thật dùng image_picker + path_provider
│   │   ├── camera_storage_io.dart          # [MỚI] Lưu/xóa file ảnh cục bộ trên Android
│   │   └── camera_storage_web.dart         # [MỚI] Encode data URI (<= 1.5 MB) trên Web
│   └── router/
│       ├── routes.dart                     # [SỬA] Thêm /transactions/new, /transactions/:id, /transactions/:id/edit
│       └── app_router.dart                 # [SỬA] Đăng ký 3 GoRoute mới + thay placeholder tab Giao dịch
├── shared/
│   └── widgets/
│       ├── amount_quick_add_bar.dart       # [MỚI] Nút gợi ý nhanh +10k, +50k, +100k, +500k
│       ├── filter_chip_bar.dart            # [MỚI] Thanh chip bộ lọc + nút Xóa tất cả
│       ├── entity_picker_bottom_sheet.dart # [MỚI] Bottom sheet chọn ví/danh mục dùng chung (011, 021)
│       └── widgets.dart                    # [SỬA] Export 3 shared widgets mới
└── features/
    └── transactions/
        ├── domain/
        │   ├── transaction_model.dart      # [MỚI] TransactionType, TransactionSource, TransactionModel, TransactionConstraints
        │   ├── transaction_filter.dart     # [MỚI] DateRangePreset, TransactionFilter, TransactionSummary, CashFlowBucket, ...
        │   ├── transaction_aggregator.dart # [MỚI] Pure functions nhóm ngày, tính summary, category totals, cashflow buckets, top N
        │   └── transaction_repository.dart # [MỚI] Interface TransactionRepository (CRUD + Reporting)
        ├── data/
        │   ├── transaction_mapper.dart     # [MỚI] Drift Transaction <-> TransactionModel
        │   └── drift_transaction_repository.dart # [MỚI] Triển khai Drift transaction, lọc SQL + không dấu, app_settings
        └── presentation/
            ├── providers/
            │   └── transaction_providers.dart # [MỚI] Toàn bộ public providers (011 + 020/021/022)
            ├── screens/
            │   ├── transactions_screen.dart        # [MỚI] Tab Giao dịch: tìm kiếm, chip lọc, tổng hợp, nhóm ngày, cuộn vô hạn
            │   ├── transaction_form_screen.dart    # [MỚI] Tạo/sửa Chi/Thu/Chuyển khoản + ảnh hóa đơn
            │   └── transaction_detail_screen.dart  # [MỚI] Chi tiết giao dịch, phóng to ảnh, Sửa / Xóa
            └── widgets/
                ├── transaction_filter_sheet.dart   # [MỚI] Bottom sheet lọc đa điều kiện
                ├── transaction_day_header.dart     # [MỚI] Tiêu đề ngày kèm tổng Thu / tổng Chi
                └── receipt_image_preview.dart      # [MỚI] Xem trước / gỡ / phóng to ảnh (io & web data URI)

test/
├── core/utils/
│   └── vietnamese_text_normalizer_test.dart
└── features/transactions/
    ├── transaction_aggregator_test.dart
    ├── drift_transaction_repository_test.dart
    └── transactions_screen_test.dart
```

## Complexity Tracking

Không có vi phạm Constitution Check.

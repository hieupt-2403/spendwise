# Tasks: Chia tiền nhóm, Xuất CSV & Cài đặt (`022-splitbill-export-settings`)

## Phase 1: Split Bills
- [x] T001 Mở rộng `lib/core/database/daos/split_bills_dao.dart` (`watchById`, `getById`, `getParticipantById`, `setParticipantPaid`)
- [x] T002 [P] Tạo domain models, hàm `splitEqually` & `SplitBillRepository` trong `lib/features/split_bills/domain/`
- [x] T003 Triển khai `SplitBillMapper` & `DriftSplitBillRepository` trong `lib/features/split_bills/data/`
- [x] T004 Tạo `split_bill_providers.dart`, `SplitBillsScreen`, `SplitBillDetailScreen`, `SplitBillFormSheet` trong `lib/features/split_bills/presentation/`

## Phase 2: CSV Export & FileExportService
- [x] T005 [P] Tạo `file_export_io.dart` (lưu file qua `path_provider`), `file_export_web.dart` (fallback clipboard an toàn) và cập nhật `lib/core/platform/file_export_service.dart`
- [x] T006 [P] Tạo `TransactionCsvBuilder` trong `lib/features/export/domain/transaction_csv_builder.dart`
- [x] T007 Tạo `ExportDataScreen` trong `lib/features/export/presentation/screens/export_data_screen.dart`

## Phase 3: Integration & Routes
- [x] T008 Đăng ký `/split-bills`, `/split-bills/:id`, `/export` trong `lib/core/router/routes.dart` & `app_router.dart`, thêm 2 thẻ truy cập trong `settings_screen.dart`

## Phase 4: Tests & Verification
- [x] T009 [P] Viết unit test `test/features/split_bills/drift_split_bill_repository_test.dart`
- [x] T010 [P] Viết unit test `test/features/export/transaction_csv_builder_test.dart`
- [x] T011 Chạy `flutter analyze` và `flutter test`
- [X] T012 Kiểm thử thủ công trên Chrome & Android *(task kiểm thử thủ công riêng để tự tick)*

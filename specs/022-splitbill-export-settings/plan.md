# Implementation Plan: `022-splitbill-export-settings`

**Date**: 2026-12-23 | **Spec**: [spec.md](spec.md)

## Technical Decisions
- **Schema**: Giữ nguyên `schemaVersion = 1`; mở rộng `SplitBillsDao` (`watchById`, `getById`, `getParticipantById`, `setParticipantPaid`).
- **Split Bills**: `lib/features/split_bills/{data,domain,presentation}` — route `/split-bills`, `/split-bills/:id`.
- **CSV Export**: `lib/features/export/domain/transaction_csv_builder.dart`, `lib/features/export/presentation/screens/export_data_screen.dart` — route `/export`, dùng `fileExportServiceProvider` với conditional import (`file_export_io.dart` dùng `path_provider`, `file_export_web.dart` fallback clipboard an toàn).
- **Settings**: Thêm 2 thẻ truy cập `/split-bills` và `/export` trong `lib/features/settings/presentation/screens/settings_screen.dart`.
- **New Dependencies**: **Không có**.

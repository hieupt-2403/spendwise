# Research & Technical Decisions: `021-budgets-saving-goals`

**Date**: 2026-12-23 | **Feature**: [spec.md](spec.md)

## 1. Tái sử dụng schema Drift `schemaVersion = 1`
- **Decision**: Không thêm/sửa cột bảng nào; tận dụng đúng 3 bảng sẵn có `budgets`, `saving_goals`, `saving_goal_contributions`. Chỉ bổ sung các hàm truy vấn còn thiếu vào `BudgetsDao` (`getById`, `watchByMonth`, `findActiveByCategoryAndMonth`) và `GoalsDao` (`watchById`, `getById`, `getContributionById`, `softDeleteContribution`).
- **Rationale**: Không phát sinh migration rủi ro, tuân thủ tuyệt đối `docs/db-schema.md`.

## 2. Nguồn số liệu đã chi cho Ngân sách
- **Decision**: Đọc reactive từ `categoryExpenseTotalProvider(CategoryDateRangeQuery)` (hoặc `categoryExpenseTotalsProvider(DateRangeQuery)`) của module `011`.
- **Rationale**: Không viết lại truy vấn tổng hợp giao dịch trong `021`, đảm bảo chuyển khoản và bản ghi đã xóa mềm luôn bị loại trừ nhất quán 100% giữa `011`, `020` và `021`.

## 3. Tính toàn vẹn `current_amount` khi nạp/xóa đóng góp mục tiêu
- **Decision**: Mọi thao tác nạp tiền (`addContribution`) và xóa mềm khoản đóng góp (`deleteContribution`) chạy trong `_db.transaction(...)`, tính lại `current_amount` từ tổng các khoản đóng góp active (hoặc cộng/trừ an toàn `>= 0`) và cập nhật `is_completed = (currentAmount >= targetAmount)`.
- **Rationale**: Tránh lệch số dư mục tiêu khi người dùng thêm/xóa liên tiếp hoặc khi đồng bộ ở module `001`.

## 4. Không thêm package mới
- **Decision**: Giữ nguyên `pubspec.yaml` (dùng sẵn `flutter_riverpod`, `go_router`, `drift`, `intl`, `equatable` và toàn bộ Shared Widgets của `010`/`011`).
- **Rationale**: Tuân thủ Nguyên tắc III (Kiểm soát Dependency).

## 5. Tổ chức feature-first
- **Decision**: Tách 2 thư mục feature rõ ràng:
  - `lib/features/budgets/{data,domain,presentation}`
  - `lib/features/goals/{data,domain,presentation}`
  Màn hình tab `/budgets` (`BudgetsHubScreen` trong `lib/features/budgets/presentation/screens/`) dùng `SegmentedButton` để chuyển giữa `BudgetsTabView` và `GoalsTabView`.
- **Rationale**: Khớp bảng sở hữu và giúp việc đọc/bảo trì song song rõ ràng.

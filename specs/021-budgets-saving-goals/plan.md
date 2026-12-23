# Implementation Plan: Ngân sách & Mục tiêu tiết kiệm

**Branch**: `feat/kien-budgets-saving-goals` *(hoặc tiếp nối sau khi commit `020`)* | **Date**: 2026-12-23 | **Spec**: [spec.md](spec.md)

## Summary
Xây dựng tab **Ngân sách (`/budgets`)** với 2 phân mục chuyển đổi bằng `SegmentedButton`:
1. **Ngân sách hàng tháng** (`lib/features/budgets/`): tạo/sửa/xóa mềm hạn mức theo danh mục Chi, chặn trùng `(categoryId, startMonth)`, theo dõi tiến độ reactive qua `categoryExpenseTotalsProvider` (`011`), cảnh báo `80%`/`100%` qua `AppProgressBar`.
2. **Mục tiêu tiết kiệm** (`lib/features/goals/`): tạo/sửa/xóa mềm mục tiêu (tái sử dụng `IconPicker`/`ColorPicker` từ `010`), nạp tiền & xem/xóa lịch sử đóng góp (`saving_goal_contributions`), tự động cập nhật `currentAmount` & `isCompleted` trong Drift transaction.

Không thêm package mới, không thay đổi `schemaVersion = 1`.

## Technical Context
- **Stack**: Flutter, Dart `^3.14.0`, Riverpod, `go_router`, Drift, `intl`, `equatable`
- **New Dependencies**: **Không có**
- **Storage**: 3 bảng sẵn có `budgets`, `saving_goals`, `saving_goal_contributions` (`schemaVersion = 1`)
- **Testing**: `flutter_test` (Drift `NativeDatabase.memory()` cho `DriftBudgetRepository` & `DriftGoalRepository`, widget test `BudgetsHubScreen` & `GoalDetailScreen`)
- **Target**: Android + Web, Light/Dark, responsive `< 600dp` / `>= 600dp` (`maxWidth = 1120dp`), offline & Guest

## Constitution Check
- I. Kiến trúc & Stack: ✅ Feature-first `lib/features/budgets/` & `lib/features/goals/`, Riverpod + `go_router` + Drift.
- II. UI Nhất quán: ✅ Tái sử dụng `AppCard`, `AppProgressBar`, `AppAmountField`, `IconPicker`, `ColorPicker`, `EntityPickerBottomSheet`, `AppDialog`, `AppEmptyState`, `AppErrorView`.
- III. Kiểm soát Dependency: ✅ Không thêm package nào.
- IV. Đa nền tảng An toàn: ✅ Không dùng phần cứng native.
- V. Ổn định (Zero-Crash): ✅ `Result<T>`, loading/empty/error đầy đủ, Drift transaction ACID.
- VI. Quy trình Nhóm: ✅ `specs/021-budgets-saving-goals` đúng dải số Kiên (`020–029`).
- VII. Chất lượng Code: ✅ Unit test nghiệp vụ ngân sách & mục tiêu bắt buộc theo Hiến pháp Nguyên tắc VII.

## Source Code Structure
```text
lib/
├── core/
│   ├── database/daos/
│   │   ├── budgets_dao.dart                  # Bổ sung getById, watchByMonth, findActiveByCategoryAndMonth
│   │   └── goals_dao.dart                    # Bổ sung watchById, getById, getContributionById, softDeleteContribution
│   └── router/
│       ├── routes.dart                       # Thêm goalDetail = '/goals/:id' & goalDetailPath
│       └── app_router.dart                   # Thay placeholder /budgets -> BudgetsHubScreen, thêm /goals/:id
├── features/
│   ├── budgets/
│   │   ├── domain/
│   │   │   ├── budget_model.dart
│   │   │   ├── budget_progress_calculator.dart
│   │   │   └── budget_repository.dart
│   │   ├── data/
│   │   │   ├── budget_mapper.dart
│   │   │   └── drift_budget_repository.dart
│   │   └── presentation/
│   │       ├── providers/budget_providers.dart
│   │       ├── screens/budgets_hub_screen.dart
│   │       └── widgets/
│   │           ├── budgets_tab_view.dart
│   │           ├── budget_card.dart
│   │           └── budget_form_sheet.dart
│   └── goals/
│       ├── domain/
│       │   ├── goal_model.dart
│       │   └── goal_repository.dart
│       ├── data/
│       │   ├── goal_mapper.dart
│       │   └── drift_goal_repository.dart
│       └── presentation/
│           ├── providers/goal_providers.dart
│           ├── screens/goal_detail_screen.dart
│           └── widgets/
│               ├── goals_tab_view.dart
│               ├── goal_card.dart
│               ├── goal_form_sheet.dart
│               └── contribution_form_sheet.dart
```

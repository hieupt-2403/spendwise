---

description: "Task list for feature 021-budgets-saving-goals (Ngân sách & Mục tiêu tiết kiệm)"
---

# Tasks: Ngân sách & Mục tiêu tiết kiệm

**Input**: Design documents from `specs/021-budgets-saving-goals/`

**Prerequisites**: Không thêm package mới; không đổi `schemaVersion = 1`.

---

## Phase 1: Foundational (Mở rộng DAO)

- [x] T001 [P] Bổ sung `getById`, `watchByMonth`, `findActiveByCategoryAndMonth` vào `lib/core/database/daos/budgets_dao.dart`
- [x] T002 [P] Bổ sung `watchById`, `getById`, `getContributionById`, `softDeleteContribution`, `sumActiveContributions` vào `lib/core/database/daos/goals_dao.dart`
- [x] T003 Chạy `dart run build_runner build --delete-conflicting-outputs` nếu DAO thay đổi cần sinh lại `.g.dart` (phụ thuộc T001, T002)

## Phase 2: User Story 1 — Ngân sách hàng tháng & Cảnh báo 80%/100% (Priority: P1) 🎯 MVP

- [x] T004 [P] [US1] Tạo `BudgetConstraints`, `BudgetModel`, `BudgetWithProgress` trong `lib/features/budgets/domain/budget_model.dart`
- [x] T005 [P] [US1] Tạo hàm thuần tính tiến độ & trạng thái cảnh báo `calculateBudgetProgress` trong `lib/features/budgets/domain/budget_progress_calculator.dart`
- [x] T006 [P] [US1] Tạo interface `BudgetRepository` trong `lib/features/budgets/domain/budget_repository.dart` và `budget_mapper.dart` trong `lib/features/budgets/data/budget_mapper.dart`
- [x] T007 [US1] Triển khai `DriftBudgetRepository` (chặn trùng `(categoryId, startMonth)`, validation `1..999_999_999_999`, soft delete) trong `lib/features/budgets/data/drift_budget_repository.dart` (phụ thuộc T001, T004, T006)
- [x] T008 [P] [US1] Viết unit test `DriftBudgetRepository` & `calculateBudgetProgress` (mốc `<80%`, `80%`, `>=100%`, chặn trùng danh mục+tháng, chuyển khoản không làm tăng chi) trong `test/features/budgets/drift_budget_repository_test.dart` (phụ thuộc T005, T007)
- [x] T009 [US1] Tạo `budgetRepositoryProvider`, `selectedBudgetMonthProvider`, `budgetsForMonthProvider`, `budgetsWithProgressProvider`, `budgetControllerProvider` trong `lib/features/budgets/presentation/providers/budget_providers.dart` (phụ thuộc T007)
- [x] T010 [P] [US1] Tạo `BudgetCard` (dùng `CategoryIcon`, `AppProgressBar`, cảnh báo `"Sắp chạm hạn mức"` / `"Vượt ... ₫"`, nút Sửa/Xóa) trong `lib/features/budgets/presentation/widgets/budget_card.dart`
- [x] T011 [P] [US1] Tạo `BudgetFormSheet` (tái sử dụng `EntityPickerBottomSheet` & `AppAmountField`, validation) trong `lib/features/budgets/presentation/widgets/budget_form_sheet.dart`
- [x] T012 [US1] Tạo `BudgetsTabView` (thanh chuyển tháng, thẻ tổng quan tháng, responsive 1/2 cột, empty/loading/error) trong `lib/features/budgets/presentation/widgets/budgets_tab_view.dart` (phụ thuộc T009–T011)

## Phase 3: User Story 2 — Mục tiêu tiết kiệm & Lịch sử nạp tiền (Priority: P1)

- [x] T013 [P] [US2] Tạo `GoalConstraints`, `SavingGoalModel`, `SavingGoalContributionModel` trong `lib/features/goals/domain/goal_model.dart`
- [x] T014 [P] [US2] Tạo interface `GoalRepository` trong `lib/features/goals/domain/goal_repository.dart` và `goal_mapper.dart` trong `lib/features/goals/data/goal_mapper.dart`
- [x] T015 [US2] Triển khai `DriftGoalRepository` (`addContribution`/`deleteContribution` trong Drift transaction, tự tính lại `currentAmount` & `isCompleted`) trong `lib/features/goals/data/drift_goal_repository.dart` (phụ thuộc T002, T013, T014)
- [x] T016 [P] [US2] Viết unit test `DriftGoalRepository` (tạo/sửa/xóa mềm, nạp đạt `100%` tự `isCompleted = true`, xóa khoản nạp quay về `false`, chặn `amount <= 0` & tên `> 40` ký tự) trong `test/features/goals/drift_goal_repository_test.dart` (phụ thuộc T015)
- [x] T017 [US2] Tạo `goalRepositoryProvider`, `goalsProvider`, `goalByIdProvider`, `goalContributionsProvider`, `goalControllerProvider` trong `lib/features/goals/presentation/providers/goal_providers.dart` (phụ thuộc T015)
- [x] T018 [P] [US2] Tạo `GoalCard` trong `lib/features/goals/presentation/widgets/goal_card.dart`
- [x] T019 [P] [US2] Tạo `GoalFormSheet` (tái sử dụng `IconPicker`, `ColorPicker`, `AppAmountField`) trong `lib/features/goals/presentation/widgets/goal_form_sheet.dart`
- [x] T020 [P] [US2] Tạo `ContributionFormSheet` (chọn ví tùy chọn qua `EntityPickerBottomSheet`, `AppAmountField`, ngày nạp, ghi chú) trong `lib/features/goals/presentation/widgets/contribution_form_sheet.dart`
- [x] T021 [US2] Tạo `GoalsTabView` trong `lib/features/goals/presentation/widgets/goals_tab_view.dart` (phụ thuộc T017–T019)
- [x] T022 [US2] Tạo `GoalDetailScreen` (tiến độ, badge `"Đã hoàn thành"`, nút Nạp tiền/Sửa/Xóa, lịch sử đóng góp có xóa mềm xác nhận `AppDialog`) trong `lib/features/goals/presentation/screens/goal_detail_screen.dart` (phụ thuộc T017, T019, T020)

## Phase 4: Integration, Routes & Widget Tests (Priority: P2)

- [x] T023 [US3] Tạo `BudgetsHubScreen` (`SegmentedButton` chuyển giữa `BudgetsTabView` và `GoalsTabView`) trong `lib/features/budgets/presentation/screens/budgets_hub_screen.dart` (phụ thuộc T012, T021)
- [x] T024 [US3] Đăng ký `AppRoutes.goalDetail` (`/goals/:id`, `goalDetailPath`) trong `lib/core/router/routes.dart` và thay placeholder `/budgets` bằng `BudgetsHubScreen` trong `lib/core/router/app_router.dart` (phụ thuộc T022, T023)
- [x] T025 [P] [US3] Viết widget test cho `BudgetsHubScreen` (chuyển 2 phân mục, empty state, cảnh báo `80%`/`100%`) và `GoalDetailScreen` (badge hoàn thành, danh sách đóng góp) trong `test/features/budgets/budgets_hub_screen_test.dart`

## Phase 5: Polish, Kiểm chứng tự động & Kiểm thử thủ công

- [x] T026 Rà soát style (không hardcode màu/fontSize/spacing, không `print()`/`TODO`), chạy `flutter analyze`, `flutter test` và `flutter build web`
- [x] T027 Kiểm thử thủ công theo `specs/021-budgets-saving-goals/quickstart.md` trên **Chrome** và **Android emulator** *(task kiểm thử thủ công riêng để tự tick)*

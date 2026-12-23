# Interface & Provider Contracts: `021-budgets-saving-goals`

## 1. Repository Contracts (trả về `Result<T>`)

### `BudgetRepository` (`lib/features/budgets/domain/budget_repository.dart`)
- `Stream<List<BudgetModel>> watchBudgetsForMonth(DateTime monthStart)`
- `Stream<BudgetModel?> watchBudgetById(String id)`
- `Future<Result<BudgetModel>> createBudget({required String categoryId, required int amountLimit, required DateTime month})` *(chặn trùng `(categoryId, startMonth)` active)*
- `Future<Result<BudgetModel>> updateBudget({required String id, required int amountLimit})`
- `Future<Result<void>> deleteBudget(String id)` *(soft delete)*

### `GoalRepository` (`lib/features/goals/domain/goal_repository.dart`)
- `Stream<List<SavingGoalModel>> watchGoals()`
- `Stream<SavingGoalModel?> watchGoalById(String id)`
- `Stream<List<SavingGoalContributionModel>> watchContributions(String goalId)`
- `Future<Result<SavingGoalModel>> createGoal({required String name, required int targetAmount, DateTime? targetDate, required String iconKey, required String colorHex})`
- `Future<Result<SavingGoalModel>> updateGoal({required String id, required String name, required int targetAmount, DateTime? targetDate, required String iconKey, required String colorHex})` *(cập nhật lại `isCompleted`)*
- `Future<Result<void>> deleteGoal(String id)` *(soft delete)*
- `Future<Result<SavingGoalContributionModel>> addContribution({required String goalId, String? walletId, required int amount, required DateTime contributedAt, String? note})` *(Drift transaction: insert + recompute `currentAmount` + `isCompleted`)*
- `Future<Result<void>> deleteContribution(String contributionId)` *(Drift transaction: soft delete + recompute `currentAmount` + `isCompleted`)*

## 2. Public Riverpod Providers

### Budgets (`lib/features/budgets/presentation/providers/budget_providers.dart`)
| Provider | Kiểu | Mô tả |
| --- | --- | --- |
| `budgetRepositoryProvider` | `Provider<BudgetRepository>` | Cấp instance repository gắn `appDatabaseProvider` |
| `selectedBudgetMonthProvider` | `NotifierProvider<SelectedBudgetMonthNotifier, DateTime>` | Tháng đang xem (mặc định ngày `01` tháng hiện tại) |
| `budgetsForMonthProvider` | `StreamProvider.family<List<BudgetModel>, DateTime>` | Danh sách ngân sách active của tháng |
| `budgetsWithProgressProvider` | `Provider<AsyncValue<List<BudgetWithProgress>>>` | Kết hợp `budgetsForMonthProvider` + `categoryExpenseTotalsProvider` (`011`) |
| `budgetControllerProvider` | `AsyncNotifierProvider<BudgetController, void>` | Create / Update / Delete trả `Result<T>` |

### Goals (`lib/features/goals/presentation/providers/goal_providers.dart`)
| Provider | Kiểu | Mô tả |
| --- | --- | --- |
| `goalRepositoryProvider` | `Provider<GoalRepository>` | Cấp instance repository gắn `appDatabaseProvider` |
| `goalsProvider` | `StreamProvider<List<SavingGoalModel>>` | Danh sách mục tiêu active |
| `goalByIdProvider` | `StreamProvider.family<SavingGoalModel?, String>` | Chi tiết 1 mục tiêu |
| `goalContributionsProvider` | `StreamProvider.family<List<SavingGoalContributionModel>, String>` | Lịch sử nạp tiền của 1 mục tiêu |
| `goalControllerProvider` | `AsyncNotifierProvider<GoalController, void>` | CRUD mục tiêu + nạp/xóa đóng góp |

## 3. Route Contracts (`lib/core/router/routes.dart`)
| Constant | Path | Screen | Ghi chú |
| --- | --- | --- | --- |
| `AppRoutes.budgets` | `/budgets` | `BudgetsHubScreen` | Thay placeholder tab Ngân sách (2 phân mục: Ngân sách / Mục tiêu) |
| `AppRoutes.goalDetail` | `/goals/:id` | `GoalDetailScreen` | Chi tiết mục tiêu, nút Nạp tiền, lịch sử đóng góp, Sửa/Xóa |

Helper: `AppRoutes.goalDetailPath(String id) => '/goals/$id';`

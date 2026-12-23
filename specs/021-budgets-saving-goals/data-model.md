# Data Model: `021-budgets-saving-goals`

**Date**: 2026-12-23 | **Database Schema Change**: **Không có** (`schemaVersion = 1`).

## 1. Ngân sách (`lib/features/budgets/domain/`)

### `BudgetConstraints`
- `minAmountLimit = 1`
- `maxAmountLimit = 999999999999`
- `defaultAlertThresholds = [80, 100]`

### `BudgetModel` (`Equatable`)
| Field | Type | Ràng buộc |
| --- | --- | --- |
| `id` | `String` | UUID v4 |
| `categoryId` | `String` | FK → `categories.id` (loại `expense`) |
| `amountLimit` | `int` | `1..999_999_999_999` (VND nguyên) |
| `period` | `String` | Mặc định `'monthly'` |
| `startMonth` | `DateTime` | Ngày `01` `00:00:00` local (`YYYY-MM-01`) |
| `alertThresholds` | `List<int>` | Mặc định `[80, 100]` |
| `createdAt`, `updatedAt` | `DateTime` | UTC |

### `BudgetWithProgress` (`Equatable`)
- `budget`: `BudgetModel`
- `spentAmount`: `int` (từ `categoryExpenseTotalProvider`)
- `progress`: `double` (`amountLimit <= 0 ? 0.0 : spentAmount / amountLimit`)
- `remainingAmount`: `int` (`amountLimit - spentAmount`, có thể âm khi vượt)
- `status`: `BudgetProgressStatus` (`safe` `< 0.80`, `warning` `0.80..<1.0`, `exceeded` `>= 1.0`)

---

## 2. Mục tiêu tiết kiệm (`lib/features/goals/domain/`)

### `GoalConstraints`
- `minNameLength = 1`, `maxNameLength = 40`
- `minAmount = 1`, `maxAmount = 999999999999`
- `maxNoteLength = 200`

### `SavingGoalModel` (`Equatable`)
| Field | Type | Ràng buộc |
| --- | --- | --- |
| `id` | `String` | UUID v4 |
| `name` | `String` | `1–40` ký tự (trim) |
| `targetAmount` | `int` | `1..999_999_999_999` |
| `currentAmount` | `int` | `>= 0` (đồng bộ từ các khoản đóng góp active) |
| `targetDate` | `DateTime?` | Tùy chọn |
| `iconKey` | `String` | Từ `AppIconRegistry` |
| `colorHex` | `String` | Từ `ColorPicker` (palette 12 màu `MASTER.md`) |
| `isCompleted` | `bool` | `currentAmount >= targetAmount` |
| `createdAt`, `updatedAt` | `DateTime` | UTC |

### `SavingGoalContributionModel` (`Equatable`)
| Field | Type | Ràng buộc |
| --- | --- | --- |
| `id` | `String` | UUID v4 |
| `goalId` | `String` | FK → `saving_goals.id` |
| `walletId` | `String?` | Tùy chọn, FK → `wallets.id` |
| `amount` | `int` | `1..999_999_999_999` |
| `contributedAt` | `DateTime` | UTC (hiển thị theo giờ local) |
| `note` | `String?` | Tùy chọn, `<= 200` ký tự |
| `createdAt`, `updatedAt` | `DateTime` | UTC |

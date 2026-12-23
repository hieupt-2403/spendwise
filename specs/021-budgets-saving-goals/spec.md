# Feature Specification: Ngân sách & Mục tiêu tiết kiệm

**Feature Branch**: `feat/kien-dashboard-analytics` *(khuyến nghị tách nhánh `feat/kien-budgets-saving-goals` từ `dev` sau khi merge `020`)*

**Spec Directory**: `specs/021-budgets-saving-goals`

**Created**: 2026-12-23

**Status**: Draft (Clarified — Ready for Planning)

**Input**: Module `021-budgets-saving-goals` của SpendWise — xây dựng tab **Ngân sách (`/budgets`)** gồm 2 phân mục: **Ngân sách hàng tháng theo danh mục** (tạo/sửa/xóa mềm, theo dõi tiến độ tự động qua `categoryExpenseTotalProvider` của `011`, cảnh báo `80%` vàng & `100%` đỏ qua `AppProgressBar`, chuyển đổi tháng xem lại) và **Mục tiêu tiết kiệm** (tạo/sửa/xóa mềm, nạp tiền kèm lịch sử đóng góp `saving_goal_contributions`, tự đánh dấu hoàn thành khi đạt `target_amount`, tái sử dụng `IconPicker`/`ColorPicker` từ `010` và `EntityPickerBottomSheet` từ `011`).

---

## Clarifications

### Session 2026-12-23

*(Chạy tự động — chọn phương án đề xuất hợp lý nhất theo Hiến pháp, `MASTER.md`, `docs/db-schema.md` và hợp đồng `010`/`011`.)*

- **Q**: Một danh mục Chi có được tạo nhiều ngân sách trong cùng một tháng không?
  → **A**: **Phương án A (Recommended)** — **Mỗi danh mục chỉ có tối đa 1 ngân sách đang hoạt động trong cùng 1 tháng** (`start_month` chuẩn hóa về ngày `01` giờ địa phương `YYYY-MM-01`). Khi tạo trùng danh mục + tháng, hệ thống chặn kèm thông báo tiếng Việt thân thiện gợi ý chỉnh sửa hạn mức hiện có.
- **Q**: Khi người dùng **nạp tiền vào mục tiêu tiết kiệm** và chọn ví nguồn (`wallet_id`), số dư ví nguồn được xử lý thế nào?
  → **A**: **Phương án B (Updated per user feedback 2026-12-23)** — Ghi bản ghi vào `saving_goal_contributions` và cộng dồn `saving_goals.current_amount` trong cùng Drift transaction (không tạo transaction Chi để không làm sai lệch báo cáo Chi tiêu tháng). Khi có chọn ví nguồn (`wallet_id`), hệ thống **kiểm tra ví đang hoạt động và đủ số dư** (`amount <= currentBalance`, chặn nếu vượt quá), đồng thời **trừ trực tiếp** các khoản đóng góp active vào công thức tính số dư ví (`computeBalance` và `DriftWalletRepository.watchAllWallets`). Khi xóa mềm 1 khoản đóng góp, số dư ví nguồn tự động hoàn lại.
- **Q**: Các mốc cảnh báo ngân sách và cách hiển thị trên UI?
  → **A**: **Phương án A (Recommended)** — Mặc định `alert_thresholds = [80, 100]` theo bảng `budgets`:
  - `< 80%`: màu `primary` (an toàn).
  - `80% – < 100%`: màu `warning` + banner/nhãn cảnh báo `"Sắp chạm hạn mức"`.
  - `>= 100%`: màu `danger` + thanh đầy `100%` + nhãn `"Vượt ... ₫"`.
- **Q**: Cách tổ chức giao diện tab **Ngân sách (`/budgets`)**?
  → **A**: **Phương án A (Recommended)** — Dùng `SegmentedButton` 2 phân mục ngay trong tab `/budgets`: **Ngân sách** (mặc định) và **Mục tiêu tiết kiệm**. Giữ nguyên 5 tab chuẩn của SpendWise.
- **Q**: Mục tiêu tiết kiệm có tự động hoàn thành khi nạp đủ hoặc vượt `target_amount` không?
  → **A**: **Phương án A (Recommended)** — Khi `current_amount >= target_amount`, tự động đặt `is_completed = true` và hiển thị badge `"Đã hoàn thành"` (màu `success`). Vẫn cho phép người dùng nạp thêm hoặc sửa `target_amount`; nếu sửa `target_amount > current_amount` hoặc xóa khoản đóng góp làm `current_amount < target_amount`, tự động đặt lại `is_completed = false`.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Quản lý Ngân sách tháng theo danh mục & Cảnh báo 80%/100% (Priority: P1) 🎯 MVP

Người dùng mở tab **Ngân sách**, chọn tháng muốn xem (mặc định tháng hiện tại), tạo hạn mức chi tiêu theo từng danh mục Chi, xem thanh tiến độ `AppProgressBar` tự cập nhật theo giao dịch thực tế (`categoryExpenseTotalProvider`), nhận cảnh báo trực quan ở mốc `80%` và `100%`, và có thể sửa/xóa mềm ngân sách.

**Why this priority**: Giúp người dùng kiểm soát chi tiêu chủ động theo từng danh mục và nhìn thấy ngay mức cảnh báo trước khi vượt hạn mức.

**Independent Test**: Tạo ngân sách `1.000.000 ₫` cho danh mục `Ăn uống` ở tháng hiện tại. Thêm các khoản Chi `700.000 ₫` (màu `primary` — `70%`), `150.000 ₫` (màu `warning` — `85%`), `200.000 ₫` (màu `danger` — `105%`, `"Vượt 50.000 ₫"`). Thêm 1 khoản Chuyển khoản `500.000 ₫` → xác nhận tiến độ không đổi.

**Acceptance Scenarios**:

1. **Given** tháng hiện tại chưa có ngân sách nào, **When** mở tab Ngân sách, **Then** hiển thị `AppEmptyState` hướng dẫn tạo ngân sách đầu tiên kèm nút `"Tạo ngân sách"`.
2. **Given** người dùng bấm `"Tạo ngân sách"`, **When** chọn danh mục `Ăn uống`, nhập hạn mức `1.000.000 ₫` và lưu, **Then** ngân sách xuất hiện với tổng quan tháng (`Tổng đã chi`, `Tổng hạn mức`, `Còn lại`).
3. **Given** danh mục `Ăn uống` đã có ngân sách trong tháng `12/2026`, **When** tạo thêm ngân sách `Ăn uống` trong `12/2026`, **Then** bị chặn kèm thông báo tiếng Việt.
4. **Given** ngân sách `Ăn uống` có hạn mức `1.000.000 ₫`, **When** tổng chi trong tháng đạt `850.000 ₫` (85%), **Then** `AppProgressBar` đổi sang màu `warning` và hiện nhãn cảnh báo sắp chạm hạn mức.
5. **Given** tổng chi đạt `1.200.000 ₫` (120%), **When** hiển thị thẻ ngân sách, **Then** `AppProgressBar` đầy `100%` màu `danger` kèm chữ `"Vượt 200.000 ₫"`.
6. **Given** người dùng chuyển sang **tháng trước** hoặc **tháng sau**, **When** dữ liệu cập nhật, **Then** hiển thị đúng danh sách ngân sách và chi tiêu của tháng đó.

---

### User Story 2 - Quản lý Mục tiêu tiết kiệm & Nạp tiền (Priority: P1)

Người dùng chuyển sang phân mục **Mục tiêu tiết kiệm**, tạo mục tiêu mới (tên, số tiền mục tiêu, hạn mục tiêu tùy chọn, icon & màu từ `IconPicker`/`ColorPicker`), nạp tiền đóng góp (chọn ví ghi chú tùy chọn, ngày nạp, ghi chú), xem lịch sử đóng góp, xóa mềm khoản đóng góp hoặc xóa mềm mục tiêu.

**Why this priority**: Mục tiêu tiết kiệm hoàn thiện trải nghiệm lập kế hoạch tài chính cá nhân bên cạnh kiểm soát chi tiêu.

**Independent Test**: Tạo mục tiêu `"Mua laptop"` `20.000.000 ₫`. Nạp `15.000.000 ₫` → tiến độ `75%`. Nạp thêm `5.000.000 ₫` → tự động `is_completed = true` (`100%`, badge `"Đã hoàn thành"`). Xóa khoản nạp `5.000.000 ₫` → `current_amount` giảm về `15.000.000 ₫`, `is_completed = false`.

**Acceptance Scenarios**:

1. **Given** chưa có mục tiêu nào, **When** chọn phân mục **Mục tiêu tiết kiệm**, **Then** hiển thị `AppEmptyState` kèm nút `"Tạo mục tiêu"`.
2. **Given** người dùng tạo mục tiêu `"Du lịch"` (`5.000.000 ₫`, chọn icon/màu, ngày dự kiến tùy chọn), **When** lưu thành công, **Then** thẻ mục tiêu hiển thị `0 / 5.000.000 ₫`, `0%`.
3. **Given** mục tiêu `"Du lịch"` (`5.000.000 ₫`), **When** nạp `2.000.000 ₫` rồi nạp tiếp `3.000.000 ₫`, **Then** `current_amount = 5.000.000 ₫`, `is_completed = true` và có 2 dòng trong lịch sử đóng góp.
4. **Given** người dùng xóa mềm 1 khoản đóng góp `3.000.000 ₫` (có xác nhận `AppDialog`), **When** lưu xong, **Then** `current_amount` tự giảm về `2.000.000 ₫` và `is_completed` quay lại `false`.
5. **Given** người dùng nhập số tiền mục tiêu `<= 0`, số tiền nạp `<= 0` hoặc tên trống / vượt `40` ký tự, **When** bấm lưu, **Then** bị chặn kèm thông báo tiếng Việt.

---

### User Story 3 - Light/Dark, Responsive, Offline & Xử lý lỗi (Priority: P2)

Cả hai phân mục Ngân sách và Mục tiêu tiết kiệm hiển thị đẹp ở Light/Dark mode, Mobile 1 cột (`< 600dp`), Tablet/Desktop 2 cột (`>= 600dp`, `maxWidth = 1120dp`), hoạt động hoàn toàn offline/Guest và có đầy đủ trạng thái loading/empty/error.

**Acceptance Scenarios**:
1. **Given** màn hình `< 600dp` hoặc `> 1024dp` ở cả Light/Dark mode, **When** mở `/budgets` và các form/chi tiết, **Then** không tràn ngang, số tiền luôn dùng `tabular figures` và `CurrencyFormatter`.
2. **Given** thiết bị mất mạng hoặc chế độ Guest, **When** tạo/sửa/xóa ngân sách và mục tiêu/đóng góp, **Then** lưu cục bộ thành công vào Drift.

---

### Edge Cases

- **Danh mục đã lưu trữ nhưng còn ngân sách cũ**: Thẻ ngân sách vẫn hiển thị đúng tên, icon, màu từ `allCategoriesMapProvider` (gắn nhãn `(Đã lưu trữ)` nếu cần); picker tạo ngân sách mới chỉ hiện danh mục Chi **đang hoạt động**.
- **Giao dịch chuyển khoản / đã xóa mềm**: Không tính vào chi tiêu của ngân sách (được đảm bảo bởi `categoryExpenseTotalProvider`).
- **Số tiền vượt giới hạn VND**: Áp dụng giới hạn `1..999_999_999_999 ₫` đồng bộ với `011`.
- **Trạng thái nạp tiền khi đã hoàn thành**: Vẫn cho nạp thêm (ví dụ vượt `100%`), thanh tiến độ kẹp fill tối đa `100%`, nhãn vẫn hiển thị đúng `%` và số tiền thực tế.
- **Xóa mềm mục tiêu có nhiều khoản đóng góp**: Đánh dấu `deleted_at` trên mục tiêu; các khoản đóng góp không hiển thị trong danh sách active nữa.
- **Chuyển tháng trong Ngân sách ở biên năm**: Tháng `01/2026` lùi về `12/2025`; tháng `12/2026` tiến lên `01/2027`.

---

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Tab **Ngân sách** (`/budgets`) MUST có 2 phân mục chuyển đổi bằng `SegmentedButton`: **Ngân sách** và **Mục tiêu tiết kiệm**.
- **FR-002**: Phân mục **Ngân sách** MUST cho phép chuyển tháng (`Tháng trước`/`Tháng sau`), hiển thị thẻ tổng quan tháng (`Tổng đã chi`, `Tổng hạn mức`, `Còn lại`) và danh sách ngân sách kèm `AppProgressBar`.
- **FR-003**: Hệ thống MUST cho phép tạo, sửa hạn mức và xóa mềm ngân sách theo danh mục Chi (`amount_limit` trong `1..999_999_999_999`), chặn trùng `(category_id, start_month)` cho bản ghi chưa xóa mềm.
- **FR-004**: Số tiền đã chi của mỗi ngân sách MUST lấy reactive từ `categoryExpenseTotalProvider` của `011` (loại trừ `transfer` và `deleted_at != null`).
- **FR-005**: Cảnh báo ngân sách MUST sử dụng mốc `[80, 100]` (`< 80%` `primary`, `80% – < 100%` `warning`, `>= 100%` `danger` kèm chữ `"Vượt ... ₫"`).
- **FR-006**: Phân mục **Mục tiêu tiết kiệm** MUST cho phép tạo, sửa và xóa mềm mục tiêu (`name` `1–40` ký tự, `target_amount` `1..999_999_999_999`, `target_date` tùy chọn, `icon`, `color` từ `IconPicker`/`ColorPicker`).
- **FR-007**: Hệ thống MUST cho phép nạp tiền vào mục tiêu (`saving_goal_contributions`, `amount` `1..999_999_999_999`, `wallet_id` tùy chọn, `contributed_at`, `note` `<= 200` ký tự) và xóa mềm khoản đóng góp; cập nhật `current_amount` và `is_completed` **bên trong 1 Drift transaction**.
- **FR-008**: Hệ thống MUST tự động đánh dấu `is_completed = true` khi `current_amount >= target_amount` và hoàn lại `false` khi `current_amount < target_amount`.
- **FR-009**: Toàn bộ UI MUST tuân thủ `MASTER.md`, tái sử dụng `IconPicker`/`ColorPicker` (`010`), `EntityPickerBottomSheet` (`011`), `AppAmountField`, `AppProgressBar`, `AppCard`, `AppDialog`, `AppEmptyState`, `AppErrorView`, `AppLoading`; không hardcode màu/spacing/fontSize.
- **FR-010**: Phạm vi `021` **KHÔNG** bao gồm Push/Local Notification nền (`012`), Split Bill, Export file hay Cài đặt nâng cao (`022`), và **KHÔNG** thay đổi `schemaVersion` Drift (giữ nguyên `1`).

### Key Entities

- **BudgetModel**: `id`, `categoryId`, `amountLimit`, `period` (`monthly`), `startMonth` (ngày `01` local), `alertThresholds` (`[80, 100]`), `createdAt`, `updatedAt`.
- **BudgetWithProgress**: kết hợp `BudgetModel` + `spentAmount` (từ `categoryExpenseTotalProvider`) + `progress` (`spent / limit`) + `status` (`safe`/`warning`/`exceeded`).
- **SavingGoalModel**: `id`, `name`, `targetAmount`, `currentAmount`, `targetDate?`, `iconKey`, `colorHex`, `isCompleted`, `createdAt`, `updatedAt`.
- **SavingGoalContributionModel**: `id`, `goalId`, `walletId?`, `amount`, `contributedAt`, `note?`, `createdAt`, `updatedAt`.

---

## Success Criteria *(mandatory)*

- **SC-001**: Tiến độ ngân sách cập nhật tức thì (0 sai lệch VND) ngay khi thêm/sửa/xóa giao dịch Chi, và không thay đổi với giao dịch Chuyển khoản.
- **SC-002**: Cộng/trừ `saving_goals.current_amount` và trạng thái `is_completed` luôn khớp 100% với tổng các khoản đóng góp chưa xóa mềm trong `saving_goal_contributions`.
- **SC-003**: `flutter analyze` sạch lỗi, unit test nghiệp vụ ngân sách & mục tiêu pass 100%, hiển thị đúng Light/Dark trên Mobile (`< 600dp`) và Web (`> 1024dp`).

---

## Assumptions

- Dùng sẵn 3 bảng `budgets`, `saving_goals`, `saving_goal_contributions` trong Drift `schemaVersion = 1`.
- Chỉ thêm các query còn thiếu vào `BudgetsDao` và `GoalsDao` (không đổi cấu trúc bảng), sau đó chạy `build_runner` nếu cần sinh lại `.g.dart`.
- Chưa cần thêm bất kỳ package mới nào vào `pubspec.yaml`.

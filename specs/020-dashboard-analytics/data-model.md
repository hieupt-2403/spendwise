# Data Model (Domain & Presentation Models): `020-dashboard-analytics`

**Date**: 2026-12-23 | **Database Schema Change**: **Không có** (`schemaVersion` giữ nguyên `1`).

Module `020` chỉ đọc dữ liệu thông qua các provider của `010` (`wallets`, `categories`) và `011` (`transactions`), sau đó chuyển đổi sang các Value Object bất biến (`Equatable`) để phục vụ UI và biểu đồ.

---

## 1. Entities trong `lib/features/analytics/domain/`

### 1.1. `AnalyticsPeriodType` (enum)
| Giá trị | Nhãn tiếng Việt | Khoảng thời gian local | Granularity Bar | Granularity Line |
| --- | --- | --- | --- | --- |
| `week` | `Tuần` | Thứ 2 `00:00:00.000` → Chủ nhật `23:59:59.999` | `day` (7 mốc) | `day` (7 mốc) |
| `month` | `Tháng` | Ngày `01` `00:00:00.000` → ngày cuối tháng `23:59:59.999` | `week` (4–6 mốc) | `day` (28–31 mốc) |
| `year` | `Năm` | `01/01` `00:00:00.000` → `31/12` `23:59:59.999` | `month` (12 mốc) | `month` (12 mốc) |

### 1.2. `AnalyticsPeriod` (`Equatable`)
| Field | Type | Ràng buộc / Mô tả |
| --- | --- | --- |
| `type` | `AnalyticsPeriodType` | `week` / `month` / `year` (mặc định `month`) |
| `anchorDate` | `DateTime` | Ngày local chuẩn hóa đầu kỳ (Thứ 2 / mùng 1 / `01/01`) |
| `start` | `DateTime` | Mốc bắt đầu local `00:00:00.000` (inclusive) |
| `end` | `DateTime` | Mốc kết thúc local `23:59:59.999` (inclusive) |
| `label` | `String` | `dd/MM – dd/MM/yyyy` (Tuần), `Tháng MM/yyyy` (Tháng), `Năm yyyy` (Năm) |

**Phương thức thuần**:
- `factory AnalyticsPeriod.current(AnalyticsPeriodType type, {DateTime? now})`
- `AnalyticsPeriod previous()` — lùi 1 tuần / 1 tháng / 1 năm (xử lý an toàn ngày cuối tháng & năm nhuận).
- `AnalyticsPeriod next({DateTime? now})` — tiến 1 kỳ, **chặn không vượt quá** kỳ hiện tại.
- `bool canGoNext({DateTime? now})` — `false` nếu kỳ kế tiếp bắt đầu sau kỳ hiện tại.
- `DateRangeQuery toDateRangeQuery()` — tạo query chuẩn cho `periodSummaryProvider`, `categoryExpenseTotalsProvider`, `categoryIncomeTotalsProvider`.
- `CashFlowQuery toBarCashFlowQuery()` — chọn `TimeGranularity` phù hợp cho Bar chart.
- `CashFlowQuery toLineCashFlowQuery()` — chọn `TimeGranularity` phù hợp cho Line chart.

### 1.3. `CategoryPieSlice` (`Equatable`)
| Field | Type | Ràng buộc / Mô tả |
| --- | --- | --- |
| `id` | `String` | `categoryId` thật hoặc `'__other_group__'` khi là lát gộp nhóm |
| `label` | `String` | Tên danh mục hoặc `'Khác (N danh mục)'` |
| `amount` | `int` | VND nguyên `>= 1` |
| `percentage` | `double` | `(amount / totalAmount) * 100`, khoảng `(0, 100]` |
| `transactionCount` | `int` | Số giao dịch thuộc lát cắt `>= 1` |
| `colorHex` | `String?` | Mã HEX từ `CategoryModel.colorHex` (null với lát gộp `"Khác"`) |
| `paletteIndex` | `int` | Chỉ số dự phòng `0..11` (`11` = `cat12` cho lát gộp `"Khác"`) |
| `iconKey` | `String?` | Tên icon từ `CategoryModel.iconKey` (null với lát gộp `"Khác"`) |
| `isOtherGroup` | `bool` | `true` nếu gộp từ danh mục thứ 6 trở đi khi tổng danh mục `> 6` |

### 1.4. `CategoryPieData` (`Equatable`)
| Field | Type | Mô tả |
| --- | --- | --- |
| `type` | `TransactionType` | Chỉ nhận `expense` hoặc `income` |
| `totalAmount` | `int` | Tổng số tiền VND nguyên của toàn bộ danh mục trong kỳ (`>= 0`) |
| `chartSlices` | `List<CategoryPieSlice>` | Lát vẽ trên Pie chart (tối đa 6: Top 5 + `"Khác (N danh mục)"` nếu tổng `> 6`) |
| `legendItems` | `List<CategoryPieSlice>` | Danh sách **đầy đủ** từng danh mục cho phần chú giải bên dưới (giảm dần theo `amount`) |

### 1.5. `ChartSeriesPoint` (`Equatable`)
| Field | Type | Mô tả |
| --- | --- | --- |
| `periodStart` | `DateTime` | Ngày/tuần/tháng bắt đầu của mốc (local `00:00:00`) |
| `axisLabel` | `String` | Nhãn ngắn trên trục X (`T2`..`CN`, `Tuần 1`..`Tuần 5`, `01`..`31`, `T1`..`T12`) |
| `tooltipLabel` | `String` | Nhãn đầy đủ khi chạm/hover (`Thứ 2, 21/12`, `Tuần 21/12–27/12`, `21/12/2026`, `Tháng 12/2026`) |
| `income` | `int` | Tổng thu trong mốc (VND nguyên `>= 0`, đã zero-fill) |
| `expense` | `int` | Tổng chi trong mốc (VND nguyên `>= 0`, đã zero-fill) |

---

## 2. Constants & State trong `lib/features/dashboard/`

- `DashboardConstraints`:
  - `recentTransactionsLimit = 7` (trong khoảng yêu cầu 5–10 giao dịch gần đây)
  - `maxPreviewWallets` = hiển thị toàn bộ ví đang hoạt động (cuộn ngang trên Mobile, lưới 2–3 cột trên Tablet/Desktop)
- `privacyBalanceHiddenProvider`: `NotifierProvider<PrivacyBalanceNotifier, bool>` (mặc định `false`, chỉ lưu trong phiên).

---

## 3. Quy tắc chuyển đổi & Validation

- **Loại trừ bất biến**: Giao dịch `transfer` và bản ghi `deletedAt != null` không bao giờ xuất hiện trong `CategoryPieData`, `ChartSeriesPoint`, `TransactionSummary` hay `topExpenses`.
- **Quy tắc gộp Pie chart**:
  - `rawList.length <= 6`: `chartSlices == legendItems`.
  - `rawList.length > 6`: `chartSlices` gồm 5 mục đầu + 1 `CategoryPieSlice(isOtherGroup: true, label: 'Khác (${rest.length} danh mục)', paletteIndex: 11)`. `legendItems` giữ đầy đủ toàn bộ danh mục.
- **Định dạng phần trăm**: Nếu `0 < pct < 0.1` → hiển thị `'<0,1%'`; ngược lại định dạng 1 chữ số thập phân dấu phẩy tiếng Việt (ví dụ `'33,3%'`).
- **Tỷ lệ trục Y**: `computeNiceAxisMax(int maxValue)` trả về giá trị dương `>= 1000` (làm tròn lên bội số đẹp của `1, 2, 5 × 10^n`) để đảm bảo lưới ngang `interval = maxY / 4` luôn `> 0`.

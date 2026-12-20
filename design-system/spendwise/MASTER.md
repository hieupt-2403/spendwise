# SpendWise Design System — MASTER

> **Nguồn chuẩn duy nhất (Single Source of Truth)** về giao diện cho ứng dụng **SpendWise** (Quản lý chi tiêu thông minh tích hợp AI, nền tảng Flutter Android & Web). Tài liệu này cụ thể hóa **Nguyên tắc II (UI Nhất quán)** trong [Hiến pháp Dự án](../../.specify/memory/constitution.md).

---

## 1. Nguyên tắc Thiết kế

- **Rõ ràng & Đáng tin cậy (Financial Clarity)**: Ưu tiên độ tương phản cao, khoảng trắng thoáng, phân cấp thông tin mạch lạc để người dùng kiểm soát số dư và dòng tiền trong tích tắc.
- **Số tiền là trung tâm (Number-First)**: Mọi con số tài chính bắt buộc dùng chữ số thẳng hàng (`tabular figures`), phân tách thu/chi bằng cả dấu (`+` / `-`) lẫn màu sắc ngữ nghĩa, không chỉ dựa vào màu.
- **Material 3 Mềm mại & Hiện đại**: Áp dụng ngôn ngữ Material 3 với bo góc mềm (`12dp`–`16dp`), bề mặt phân lớp nhẹ bằng sắc độ và viền mảnh thay vì đổ bóng nặng.
- **Nhất quán Light/Dark & Đa nền tảng**: Thiết kế đồng thời cho Light mode, Dark mode và thích ứng mượt giữa Android (cầm tay, thao tác một chạm) với Web (màn hình rộng, trỏ chuột).
- **Không trạng thái mù (Zero Dead-End UI)**: Mọi màn hình và tác vụ bất đồng bộ (DB, Supabase, AI Gemini, phần cứng) đều phải có biểu diễn trực quan cho `loading`, `empty` và `error` kèm hướng xử lý rõ ràng.

---

## 2. Color Tokens

Hệ màu lấy sắc **Xanh ngọc sâu (Deep Teal)** làm chủ đạo nhằm tạo cảm giác tin cậy, điềm tĩnh và cân bằng tài chính, kết hợp nền xám xanh trung tính (Slate).

### 2.1. Bảng màu Nền tảng (Core & Surface)

| Token | Vai trò | Light Mode (HEX) | Dark Mode (HEX) | Ghi chú sử dụng |
| --- | --- | --- | --- | --- |
| `primary` | Màu thương hiệu chính, CTA, trạng thái active | `#0F766E` | `#2DD4BF` | Nút chính, tab active, progress bình thường |
| `onPrimary` | Chữ/icon nằm trên nền `primary` | `#FFFFFF` | `#042F2E` | Bắt buộc dùng đúng cặp với `primary` |
| `secondary` | Màu nhấn phụ, lọc dữ liệu, liên kết chuyển khoản | `#1D4ED8` | `#60A5FA` | Nút phụ nổi bật, badge thông tin |
| `onSecondary` | Chữ/icon nằm trên nền `secondary` | `#FFFFFF` | `#0B1F3A` | Đảm bảo tương phản trên nút/chip secondary |
| `background` | Nền tổng thể của màn hình (`Scaffold`) | `#F8FAFC` | `#0B1120` | Nền dưới cùng, tách biệt nhẹ với `surface` |
| `surface` | Bề mặt thẻ (`AppCard`), bottom bar, dialog | `#FFFFFF` | `#111827` | Nền chứa nội dung chính |
| `surfaceVariant` | Bề mặt phụ, ô nhập liệu, chip, nền hover | `#EEF2F6` | `#1E293B` | Nền input, badge danh mục, skeleton |
| `outline` | Viền tương tác (input, nút viền, focus ring) | `#64748B` | `#64748B` | Đạt chuẩn tương phản UI >= 3.0:1 |
| `outlineVariant` | Đường kẻ chia mảnh, viền card trang trí | `#CBD5E1` | `#334155` | Divider, viền `AppCard` mức tinh tế |
| `onSurface` | Chữ chính, tiêu đề, số tiền mặc định | `#0F172A` | `#F8FAFC` | Nội dung quan trọng, độ tương phản cao nhất |
| `onSurfaceVariant` | Chữ phụ, mô tả, nhãn thời gian, placeholder | `#475569` | `#94A3B8` | Metadata, phụ đề, icon không active |

### 2.2. Bảng màu Ngữ nghĩa (Semantic Colors)

| Token | Ý nghĩa | Light Mode (HEX) | Dark Mode (HEX) | Quy ước áp dụng |
| --- | --- | --- | --- | --- |
| `income` | Khoản thu (tiền vào) | `#15803D` | `#4ADE80` | Luôn đi kèm tiền tố `+` |
| `expense` | Khoản chi (tiền ra) | `#DC2626` | `#F87171` | Luôn đi kèm tiền tố `-` |
| `transfer` | Chuyển khoản nội bộ / giữa ví | `#1D4ED8` | `#60A5FA` | Đi kèm biểu tượng chuyển đổi `⇄` |
| `warning` | Cảnh báo ngân sách đạt mốc `80% – < 100%` | `#B45309` | `#FBBF24` | Thanh `AppProgressBar`, banner nhắc nhở |
| `danger` | Vượt ngân sách `>= 100%`, lỗi nghiêm trọng, xóa | `#B91C1C` | `#F87171` | Nút `danger` (Dark dùng nền `#F87171` chữ `#450A0A` hoặc nền tint đỏ đậm), lỗi form |
| `success` | Thao tác thành công, ngân sách an toàn | `#15803D` | `#34D399` | Snackbar thành công, trạng thái đồng bộ xong |

### 2.3. Bảng 12 màu Danh mục & Biểu đồ (Pie Chart Palette)

Thứ tự 12 màu được chọn sao cho các lát cắt liền kề trên biểu đồ tròn phân biệt rõ rệt và chữ/icon giữ độ tương phản tốt trên cả hai chế độ sáng/tối:

| Mã token | Tên sắc độ | Light Mode (HEX) | Dark Mode (HEX) | Gợi ý ánh xạ danh mục |
| --- | --- | --- | --- | --- |
| `cat01` | Cam đất (Burnt Orange) | `#C2410C` | `#FB923C` | Ăn uống |
| `cat02` | Xanh biển (Ocean Blue) | `#0369A1` | `#38BDF8` | Di chuyển |
| `cat03` | Hồng cánh sen (Rose) | `#DB2777` | `#F472B6` | Mua sắm |
| `cat04` | Chàm (Indigo) | `#4F46E5` | `#818CF8` | Hóa đơn |
| `cat05` | Tím (Violet) | `#7C3AED` | `#A78BFA` | Giải trí |
| `cat06` | Đỏ san hô (Crimson) | `#DC2626` | `#F87171` | Sức khỏe |
| `cat07` | Ngọc lục bảo (Teal) | `#0F766E` | `#2DD4BF` | Giáo dục |
| `cat08` | Xanh lá (Emerald) | `#15803D` | `#4ADE80` | Lương |
| `cat09` | Vàng hổ phách (Amber) | `#A16207` | `#FACC15` | Thưởng |
| `cat10` | Xanh dương (Cobalt) | `#2563EB` | `#60A5FA` | Đầu tư / Tiết kiệm (mở rộng) |
| `cat11` | Xanh lơ (Cyan) | `#0E7490` | `#22D3EE` | Gia đình / Quà tặng (mở rộng) |
| `cat12` | Xám đá (Slate) | `#475569` | `#94A3B8` | Khác |

> **Quy tắc nền icon danh mục**: Nền tròn/bo góc của `CategoryIcon` dùng chính màu danh mục với độ trong suốt `12%` (Light) hoặc `18%` (Dark), còn biểu tượng bên trong dùng màu danh mục nguyên bản.

### 2.4. Kiểm chứng Độ tương phản WCAG AA

Ngưỡng chuẩn WCAG AA: **>= 4.5:1** cho văn bản thường, **>= 3.0:1** cho văn bản lớn (>= 18pt / 14pt bold) và thành phần giao diện tương tác.

| Cặp màu kiểm tra | Tỷ lệ Light | Tỷ lệ Dark | Trạng thái |
| --- | --- | --- | --- |
| `onSurface` trên `background` | `17.06 : 1` | `18.00 : 1` | Đạt WCAG AAA |
| `onSurface` trên `surface` | `17.85 : 1` | `16.96 : 1` | Đạt WCAG AAA |
| `onSurfaceVariant` trên `surface` | `7.58 : 1` | `6.92 : 1` | Đạt WCAG AA/AAA |
| `onSurfaceVariant` trên `surfaceVariant` | `6.74 : 1` | `5.71 : 1` | Đạt WCAG AA |
| `onPrimary` trên `primary` | `5.47 : 1` | `7.77 : 1` | Đạt WCAG AA |
| `onSecondary` trên `secondary` | `6.70 : 1` | `6.50 : 1` | Đạt WCAG AA |
| `income` trên `surface` | `5.02 : 1` | `10.18 : 1` | Đạt WCAG AA |
| `expense` trên `surface` | `4.83 : 1` | `6.41 : 1` | Đạt WCAG AA |
| `transfer` trên `surface` | `6.70 : 1` | `6.98 : 1` | Đạt WCAG AA |
| `warning` trên `surface` | `5.02 : 1` | `10.63 : 1` | Đạt WCAG AA |
| `danger` trên `surface` | `6.47 : 1` | `6.41 : 1` | Đạt WCAG AA |
| `outline` trên `surface` (viền input) | `4.76 : 1` | `3.73 : 1` | Đạt WCAG 1.4.11 (>= 3.0:1) |
| 12 màu `cat01`–`cat12` trên `surface` | `4.60 – 7.58 : 1` | `5.95 – 11.58 : 1` | Đạt WCAG AA |

---

## 3. Typography

### 3.1. Font chữ chính thức

- **Font chính**: `Be Vietnam Pro` — tối ưu dấu thanh tiếng Việt (không bị lệch dấu ở kích thước nhỏ hoặc đậm), hình khối hiện đại, hỗ trợ OpenType `tnum` (`tabular figures`).
- **Font dự phòng (Fallback)**: `Roboto` (Android), `sans-serif` (Web).

### 3.2. Thang TextTheme (Material 3)

| Role | Size (sp) | Weight | Line-height (sp / tỷ lệ) | Letter-spacing | Mục đích sử dụng |
| --- | --- | --- | --- | --- | --- |
| `displayLarge` | 40 | Bold (700) | 48 (1.20) | -0.5 | Số dư tổng lớn trên màn hình Dashboard (Desktop) |
| `displayMedium` | 32 | Bold (700) | 40 (1.25) | -0.25 | Số dư tổng trên Card tài sản (Mobile) |
| `displaySmall` | 28 | SemiBold (600) | 36 (1.29) | 0 | Số liệu tổng hợp theo tháng / kết quả AI |
| `headlineLarge` | 24 | Bold (700) | 32 (1.33) | 0 | Tiêu đề trang chính trên Web/Desktop |
| `headlineMedium` | 22 | SemiBold (600) | 28 (1.27) | 0 | Tiêu đề AppBar, tiêu đề biểu đồ/báo cáo |
| `headlineSmall` | 20 | SemiBold (600) | 28 (1.40) | 0 | Tiêu đề Dialog, BottomSheet |
| `titleLarge` | 18 | SemiBold (600) | 26 (1.44) | 0 | Tiêu đề khối (`AppCard`), số tiền nổi bật trong danh sách |
| `titleMedium` | 16 | SemiBold (600) | 24 (1.50) | 0.15 | Tiêu đề mục (`AppSectionHeader`), tên giao dịch |
| `titleSmall` | 14 | SemiBold (600) | 20 (1.43) | 0.1 | Tiêu đề nhóm con, nhãn tab |
| `bodyLarge` | 16 | Regular (400) | 24 (1.50) | 0.15 | Văn bản nội dung chính, input text, ghi chú giao dịch |
| `bodyMedium` | 14 | Regular (400) | 20 (1.43) | 0.25 | Nội dung mô tả, thông báo lỗi/empty state |
| `bodySmall` | 12 | Regular (400) | 16 (1.33) | 0.4 | Ngày giờ giao dịch, chú thích phụ |
| `labelLarge` | 14 | SemiBold (600) | 20 (1.43) | 0.1 | Nhãn nút `AppButton` |
| `labelMedium` | 12 | Medium (500) | 16 (1.33) | 0.5 | Nhãn chip, badge, thanh điều hướng |
| `labelSmall` | 11 | Medium (500) | 16 (1.45) | 0.5 | Nhãn rất nhỏ, chú thích trục biểu đồ |

### 3.3. Quy tắc hiển thị số tiền

- **Chữ số thẳng hàng**: BẮT BUỘC bật tính năng OpenType `tabular figures` (`tnum`) cho mọi widget hiển thị số tiền, phần trăm ngân sách và đồng hồ/ngày tháng dạng bảng để các cột số thẳng hàng khi cuộn hoặc cập nhật theo thời gian thực.
- **Định dạng tiền tệ mặc định (VND)**:
  - Dùng dấu chấm (`.`) phân tách hàng nghìn, một khoảng trắng không ngắt trước ký hiệu `₫`. Ví dụ: `1.250.000 ₫`.
  - **Tiền thu**: BẮT BUỘC có dấu `+` phía trước (`+1.250.000 ₫`) và dùng màu `income`.
  - **Tiền chi**: BẮT BUỘC có dấu `-` phía trước (`-1.250.000 ₫`) và dùng màu `expense`.
  - **Chuyển khoản**: Dùng tiền tố/biểu tượng trung tính (`⇄ 1.250.000 ₫` hoặc `1.250.000 ₫`) và màu `transfer`.
  - **Số dư âm**: Hiển thị dấu `-` sát trước số (`-1.250.000 ₫`) và dùng màu `danger`.
  - **Chế độ ẩn số dư (Privacy toggle)**: Khi người dùng bật ẩn số dư, thay phần chữ số bằng `•••••• ₫`.
  - **Xử lý tràn chữ**: Nếu số tiền quá dài trong ô hẹp, dùng `FittedBox` co nhẹ theo chiều ngang tối đa đến `0.85x` hoặc rút gọn có kiểm soát ở biểu đồ (`1,25 tr`), TUYỆT ĐỐI không cắt cụt làm sai lệch giá trị giao dịch trong `TransactionTile`.

---

## 4. Spacing, Radius, Elevation

### 4.1. Thang Spacing (bội số 4dp)

| Token | Giá trị | Quy ước sử dụng |
| --- | --- | --- |
| `spaceXs` | `4 dp` | Khoảng cách giữa icon nhỏ và chữ sát cạnh, giữa tiêu đề và phụ đề |
| `spaceSm` | `8 dp` | Khoảng cách giữa các chip, phần tử cùng nhóm, padding nội bộ nhỏ |
| `spaceMd` | `12 dp` | Khoảng cách giữa các item trong danh sách (`TransactionTile`), khoảng cách giữa các card |
| `spaceLg` | `16 dp` | Padding chuẩn của màn hình Mobile, padding bên trong `AppCard`, khoảng cách giữa các field form |
| `spaceXl` | `24 dp` | Khoảng cách giữa các section lớn (`AppSectionHeader`), padding màn hình Tablet/Desktop |
| `spaceXxl` | `32 dp` | Khoảng cách phân tách khối lớn trên Web, lề dọc của `AppEmptyState` / `AppErrorView` |

### 4.2. Thang Bo góc (Radius)

| Token | Giá trị | Thành phần áp dụng |
| --- | --- | --- |
| `radiusSmall` | `8 dp` | Chip, badge, ô checkbox, tooltip, `AppProgressBar` |
| `radiusMedium` | `12 dp` | `AppButton`, `AppTextField`, `AppAmountField`, `CategoryIcon` (nền vuông bo góc), `AppSnackbar` |
| `radiusLarge` | `16 dp` | `AppCard`, `AppDialog`, BottomSheet (bo 2 góc trên `20dp` hoặc `16dp`), khối biểu đồ |
| `radiusFull` | `999 dp` | Pill button, avatar, thanh tìm kiếm dạng viên thuốc, chấm chỉ báo |

### 4.3. Độ nổi (Elevation)

SpendWise ưu tiên **tách lớp bằng màu bề mặt (`background` vs `surface` vs `surfaceVariant`) + viền mảnh `1dp` màu `outlineVariant`** ở Light mode và **tăng sắc độ bề mặt** ở Dark mode:

| Mức | Elevation | Viền | Áp dụng |
| --- | --- | --- | --- |
| `level0` | `0 dp` | Không | Nền màn hình, section container trong suốt |
| `level1` | `1 dp` (Light) / `0 dp` (Dark) | `1 dp` `outlineVariant` | `AppCard`, `TransactionTile` nhóm |
| `level2` | `3 dp` | Không hoặc `1 dp` nhẹ | `AppBottomNav`, `NavigationRail`, FAB nổi, thanh sticky tổng kết |
| `level3` | `6 dp` | Không | `AppDialog`, BottomSheet, Dropdown menu, Date picker |

### 4.4. Vùng chạm tối thiểu (Touch Target)

- Mọi phần tử tương tác (nút, icon button, tile giao dịch, switch, chip lọc, item điều hướng) BẮT BUỘC có vùng chạm tối thiểu **`48 x 48 dp`** theo chuẩn Material 3 và khả năng tiếp cận (Accessibility), ngay cả khi icon hiển thị chỉ `20dp`–`24dp`.

---

## 5. Responsive

### 5.1. Breakpoints

| Thiết bị / Khung hình | Chiều rộng (`width`) | Số cột lưới chính | Kiểu điều hướng | Padding ngang màn hình |
| --- | --- | --- | --- | --- |
| **Mobile** | `< 600 dp` | 1 cột | `BottomNavigation` (`AppBottomNav`) | `16 dp` |
| **Tablet** | `600 dp – 1024 dp` | 2 cột | `NavigationRail` (thu gọn `72 dp`) | `24 dp` |
| **Desktop / Web rộng** | `> 1024 dp` | 2–3 cột | `NavigationRail` (mở rộng `220 dp` hoặc rail có nhãn) | `24 dp` – `32 dp` |

### 5.2. Quy tắc Layout & Max Width trên Web

- **Chuyển đổi điều hướng**:
  - Dưới `600dp`: Hiển thị `AppBottomNav` ở cạnh dưới (tối đa 4–5 đích đến chính: Tổng quan, Giao dịch, Ngân sách, Trợ lý AI / Cài đặt) và FAB thêm nhanh giao dịch.
  - Từ `600dp` trở lên: Ẩn `AppBottomNav`, chuyển sang `NavigationRail` cố định bên trái; nút "Thêm giao dịch" đặt ở đầu rail để dễ thao tác bằng chuột.
- **Giới hạn độ rộng nội dung (`maxWidth`) trên Web**:
  - Khung nội dung Dashboard, Báo cáo, Danh sách giao dịch: `maxWidth = 1120 dp`, căn giữa màn hình.
  - Khung Form (Thêm/Sửa giao dịch, Thiết lập ngân sách, Đăng nhập, Cài đặt): `maxWidth = 640 dp`, căn giữa màn hình để tránh dòng nhập liệu bị kéo giãn quá dài.
  - Hộp thoại (`AppDialog`): `minWidth = 320 dp`, `maxWidth = 480 dp`.
- **An toàn thao tác Web**: Mọi action vuốt ngang trên Mobile (như vuốt để xóa `TransactionTile`) BẮT BUỘC có nút thao tác tương đương hiển thị khi hover hoặc menu ngữ cảnh trên Web.

---

## 6. Component Spec (Shared Widgets)

Tất cả Shared Widgets dưới đây nằm trong `lib/shared/widgets/` và chỉ lấy màu/chữ/khoảng cách từ `Theme.of(context)` hoặc token của hệ thống thiết kế.

### 6.1. `AppButton`

- **Mục đích**: Nút bấm hành động chuẩn hóa trong toàn ứng dụng (lưu giao dịch, xác nhận AI, hủy, xóa).
- **Biến thể (`variant`)**:
  - `primary`: Nền `primary`, chữ `onPrimary`, dùng cho hành động chính duy nhất trên mỗi khối/màn hình.
  - `secondary`: Nền trong suốt hoặc `surfaceVariant`, viền `1dp` `outline` (hoặc không viền ở tonal), chữ `primary`/`onSurface`.
  - `text`: Không nền, không viền, chữ `primary`, dùng cho hành động phụ nhẹ.
  - `danger`: Light mode nền `danger` (`#B91C1C`) chữ `#FFFFFF`; Dark mode nền `#DC2626` hoặc tint `#F87171` chữ `#450A0A` (tương phản >= 4.5:1), dùng cho hành động phá hủy như xóa giao dịch/ví.
- **Trạng thái**:
  - `normal`: Chiều cao tối thiểu `48dp`, bo góc `radiusMedium` (`12dp`), `labelLarge`.
  - `pressed` / `hover`: Lớp phủ state layer `8%` (hover) / `12%` (pressed).
  - `disabled`: Giảm độ mờ nền/chữ (`38%`), khóa tương tác, con trỏ chuột mặc định trên Web.
  - `loading`: Hiển thị vòng xoay kích thước `18dp` cùng màu chữ, giữ nguyên chiều rộng nút để tránh giật layout, tự động khóa bấm lặp.
- **Class dự kiến**: `AppButton` (kèm enum `AppButtonVariant`).

### 6.2. `AppCard`

- **Mục đích**: Khối chứa nội dung chuẩn (tóm tắt số dư, thẻ ngân sách, thẻ gợi ý AI, nhóm giao dịch).
- **Biến thể**:
  - `elevated` (mặc định): Nền `surface`, bo góc `radiusLarge` (`16dp`), padding mặc định `16dp`, elevation `level1` + viền `1dp` `outlineVariant`.
  - `tinted`: Nền `surfaceVariant`, không đổ bóng, dùng cho thẻ gợi ý AI hoặc tóm tắt phụ.
  - `interactive`: Có hiệu ứng ripple/hover rõ ràng khi gán callback `onTap`.
- **Trạng thái**: `normal`, `pressed` (ripple), `disabled` (giảm tương phản nếu không khả dụng), `loading` (kết hợp shimmer hoặc `AppLoading`).
- **Class dự kiến**: `AppCard`.

### 6.3. `AppTextField`

- **Mục đích**: Ô nhập văn bản chuẩn (ghi chú giao dịch, tên ví, email, từ khóa tìm kiếm, prompt cho AI).
- **Biến thể**: `singleLine` (chiều cao tối thiểu `48dp`), `multiline` (ghi chú/prompt AI), `search` (bo tròn hoặc `radiusMedium`, có icon kính lúp và nút xóa nhanh).
- **Trạng thái**:
  - `normal`: Nền `surfaceVariant` (hoặc `surface`), viền `1dp` `outline`, nhãn `bodyMedium`/`labelMedium` màu `onSurfaceVariant`.
  - `focused`: Viền `2dp` màu `primary`.
  - `disabled`: Nền mờ hơn, chữ `onSurfaceVariant` `38%`, không cho focus.
  - `error`: Viền `1.5dp` màu `danger`, dòng thông báo lỗi `bodySmall` màu `danger` phía dưới.
- **Class dự kiến**: `AppTextField`.

### 6.4. `AppAmountField`

- **Mục đích**: Ô nhập số tiền chuyên biệt cho giao dịch thu/chi và hạn mức ngân sách.
- **Biến thể**:
  - `compact`: Dùng trong form phụ hoặc bộ lọc.
  - `hero`: Cỡ chữ lớn (`displaySmall` / `headlineLarge`) đặt đầu màn hình "Thêm giao dịch", căn giữa hoặc căn trái rõ ràng.
- **Đặc tả hành vi**: Bàn phím số trên mobile, tự động định dạng dấu chấm hàng nghìn theo thời gian thực (`1.250.000`), gắn hậu tố đơn vị `₫` cố định màu `onSurfaceVariant`, bật `tabular figures`, đổi màu số theo loại giao dịch (`income` / `expense` / `transfer`).
- **Trạng thái**: `normal`, `focused` (viền/con trỏ `primary`), `disabled`, `error` (số tiền `<= 0` hoặc vượt giới hạn hợp lệ -> viền và thông báo `danger`).
- **Class dự kiến**: `AppAmountField`.

### 6.5. `AppBottomNav`

- **Mục đích**: Khung điều hướng cấp cao nhất tự thích ứng theo breakpoint (`BottomNavigation` trên Mobile `< 600dp`, `NavigationRail` trên Tablet/Desktop `>= 600dp`).
- **Biến thể**: `bottomBar` (Mobile) và `rail` (Tablet/Desktop).
- **Trạng thái**: `normal` (icon nét mảnh + chữ `onSurfaceVariant`), `selected` (icon tô đặc + viên thuốc nền `primary` `14%` + chữ `primary` đậm), `pressed`/`hover`, `badge` (chấm thông báo nếu có cảnh báo ngân sách).
- **Class dự kiến**: `AppBottomNav` (hoặc `AppAdaptiveNav` làm wrapper chứa `AppBottomNav` + `NavigationRail`).

### 6.6. `AppEmptyState`

- **Mục đích**: Hiển thị khi chưa có dữ liệu (chưa có giao dịch trong tháng, chưa tạo ngân sách, kết quả tìm kiếm rỗng).
- **Biến thể**: `page` (căn giữa toàn màn hình, padding `32dp`), `inline` (nằm gọn trong một `AppCard` trên Dashboard).
- **Cấu trúc**: Icon vector cỡ `56dp`–`64dp` trong nền tròn `surfaceVariant`, tiêu đề ngắn (`titleMedium`), mô tả hướng dẫn 1–2 dòng (`bodyMedium`, `onSurfaceVariant`) và nút CTA tùy chọn (`AppButton` primary/secondary).
- **Trạng thái**: `normal` (tĩnh), có thể chuyển sang trạng thái bấm CTA (`loading` ở nút nếu có).
- **Class dự kiến**: `AppEmptyState`.

### 6.7. `AppLoading`

- **Mục đích**: Hiển thị trạng thái đang tải dữ liệu từ Drift/Supabase hoặc đang chờ phản hồi từ Gemini AI.
- **Biến thể**:
  - `inline`: Vòng xoay `CircularProgressIndicator` căn giữa kèm nhãn ngắn tùy chọn (ví dụ: "Đang phân tích hóa đơn...").
  - `overlay`: Lớp phủ bán trong suốt chặn thao tác lặp khi đang gửi/đồng bộ quan trọng.
  - `skeleton`: Khối chữ nhật bo góc `radiusMedium` mô phỏng `TransactionTile` hoặc `AppCard` khi tải danh sách.
- **Trạng thái**: Hoạt động tự động theo cờ loading; tôn trọng cài đặt giảm chuyển động (reduce motion) của hệ thống.
- **Class dự kiến**: `AppLoading`.

### 6.8. `AppErrorView`

- **Mục đích**: Hiển thị thông báo lỗi thân thiện khi tác vụ mạng, AI hoặc phần cứng thất bại (không lộ raw exception hay stack trace).
- **Biến thể**: `fullPage` (lỗi tải toàn màn hình), `banner` (lỗi cục bộ trên đầu màn hình hoặc trong card, ví dụ mất kết nối đồng bộ nhưng vẫn xem được dữ liệu offline).
- **Cấu trúc**: Icon cảnh báo màu `danger`/`warning`, thông điệp dễ hiểu cho người dùng, nút "Thử lại" (`AppButton`) để kích hoạt cơ chế retry.
- **Trạng thái**: `normal`, `retrying` (nút "Thử lại" chuyển sang `loading`).
- **Class dự kiến**: `AppErrorView`.

### 6.9. `AppSectionHeader`

- **Mục đích**: Tiêu đề phân tách các khối nội dung (ví dụ: "Giao dịch gần đây", "Ngân sách tháng 12", "Gợi ý từ AI").
- **Biến thể**: `plain` (chỉ có tiêu đề), `withAction` (tiêu đề bên trái + nút chữ "Xem tất cả" / "Tùy chỉnh" bên phải vùng chạm tối thiểu `48dp`).
- **Trạng thái**: `normal`, `pressed` (khi có action bên phải).
- **Class dự kiến**: `AppSectionHeader`.

### 6.10. `TransactionTile`

- **Mục đích**: Hiển thị một bản ghi giao dịch trong danh sách hoặc trang chi tiết ngày.
- **Biến thể**:
  - `standard`: `CategoryIcon` bên trái + tên danh mục & ghi chú/thời gian ở giữa + số tiền định dạng (`+`/`-` và `tabular figures`) bên phải.
  - `compact`: Thu gọn padding dọc cho widget "Giao dịch gần đây" trên Dashboard.
  - `aiDraft`: Có nhãn nhỏ "AI gợi ý" để người dùng rà soát trước khi lưu giao dịch quét hóa đơn/nhập tự nhiên.
- **Trạng thái**: `normal`, `pressed`/`hover`, `selected` (khi chọn nhiều), `disabled` (đang đồng bộ xóa). Chiều cao tối thiểu `64dp` (đảm bảo vùng chạm >= `48dp`).
- **Class dự kiến**: `TransactionTile`.

### 6.11. `CategoryIcon`

- **Mục đích**: Hiển thị biểu tượng đại diện cho danh mục thu/chi với màu sắc đồng nhất.
- **Biến thể**:
  - `small` (`32dp`, icon `18dp`, bo góc `radiusSmall`): Dùng trong chip lọc, chú giải biểu đồ.
  - `medium` (`40dp`–`44dp`, icon `22dp`, bo góc `radiusMedium`): Dùng trong `TransactionTile`, thẻ ngân sách.
  - `large` (`52dp`, icon `26dp`, bo góc `radiusLarge`): Dùng trong lưới chọn danh mục hoặc header chi tiết danh mục.
- **Trạng thái**: `normal` (nền tint 12%/18%, icon màu danh mục), `selected` (viền `2dp` màu danh mục hoặc nền đặc màu danh mục với icon trắng/tương phản cao), `disabled`.
- **Class dự kiến**: `CategoryIcon`.

### 6.12. `AppProgressBar`

- **Mục đích**: Thanh tiến độ theo dõi tỷ lệ sử dụng ngân sách theo danh mục hoặc tổng tháng.
- **Biến thể**: `standard` (cao `8dp`, bo góc `radiusFull`, kèm nhãn `%` và số tiền còn lại), `compact` (cao `6dp` không nhãn trong card tóm tắt).
- **Quy tắc đổi màu theo mốc**:
  - `< 80%`: Màu `primary` (hoặc `success`) — trạng thái an toàn.
  - `80% – < 100%`: Màu `warning` — cảnh báo sắp chạm ngưỡng.
  - `>= 100%`: Màu `danger` — vượt ngân sách (thanh đầy 100%, hiển thị thêm text "Vượt ... ₫").
- **Trạng thái**: `normal`, `warning`, `danger`, `loading` (hiển thị thanh nền chờ).
- **Class dự kiến**: `AppProgressBar`.

### 6.13. `AppSnackbar` & `AppDialog`

- **`AppSnackbar`**:
  - **Mục đích**: Phản hồi ngắn không chặn thao tác (lưu thành công, lỗi tạm thời, hoàn tác xóa).
  - **Biến thể**: `info`, `success`, `warning`, `error`. Bo góc `radiusMedium`, có nút action ngắn (như "Hoàn tác") khi cần; trên Web giới hạn chiều rộng tối đa `420dp` đặt góc dưới hoặc giữa dưới.
  - **Class dự kiến**: `AppSnackbar` (hoặc helper `AppSnackbar.show(...)`).
- **`AppDialog`**:
  - **Mục đích**: Xác nhận thao tác quan trọng (xóa giao dịch, đăng xuất, cảnh báo mất dữ liệu chưa đồng bộ) hoặc hiển thị chi tiết ngắn.
  - **Biến thể**: `confirm` (2 nút: `secondary`/`text` + `primary`), `destructive` (2 nút: `text` + `danger`), `info` (1 nút đóng).
  - **Trạng thái**: `normal`, `loading` (khi nút xác nhận đang xử lý async, khóa đóng ngoài vùng dialog trong lúc chờ).
  - **Class dự kiến**: `AppDialog`.

---

## 7. Icon & Illustration

### 7.1. Bộ Icon chuẩn

- BẮT BUỘC dùng **Material Symbols Rounded** (đồng bộ với phong cách bo góc mềm của SpendWise trên cả Android và Web).
- Kích thước chuẩn: `16dp` (inline nhỏ), `20dp` (trong chip/button), `24dp` (navigation/AppBar/list), `48dp`–`64dp` (empty state/error state).

### 7.2. Quy ước Icon cho 10 Danh mục mặc định

| STT | Danh mục | Loại | Tên Icon (Material Symbols Rounded) | Token màu |
| --- | --- | --- | --- | --- |
| 1 | Ăn uống | Chi | `restaurant` | `cat01` |
| 2 | Di chuyển | Chi | `directions_car` | `cat02` |
| 3 | Mua sắm | Chi | `shopping_bag` | `cat03` |
| 4 | Hóa đơn | Chi | `receipt_long` | `cat04` |
| 5 | Giải trí | Chi | `sports_esports` | `cat05` |
| 6 | Sức khỏe | Chi | `medical_services` | `cat06` |
| 7 | Giáo dục | Chi | `school` | `cat07` |
| 8 | Lương | Thu | `payments` | `cat08` |
| 9 | Thưởng | Thu | `redeem` | `cat09` |
| 10 | Khác | Thu/Chi | `category` | `cat12` |

### 7.3. Quy ước Illustration (Empty / Error / Onboarding)

- Sử dụng **Vector Composition nhẹ** (icon Material Symbols kích thước `56dp`–`64dp` kết hợp khung nền tròn/hình khối `surfaceVariant` và điểm nhấn màu `primary`/`warning`/`danger`), không nhúng ảnh PNG/JPG nặng để bảo đảm tự động đổi màu theo Light/Dark mode và tải tức thì trên Web.

---

## 8. Quy tắc Sử dụng (Do / Don't)

### Nên làm (Do)

- **LUÔN** lấy màu sắc qua `Theme.of(context).colorScheme` hoặc các token ngữ nghĩa/mở rộng (`AppColors`) đã định nghĩa trong `lib/core/theme/`.
- **LUÔN** lấy kiểu chữ qua `Theme.of(context).textTheme` và áp dụng `tabular figures` cho mọi số tiền, tỷ lệ phần trăm và bảng số liệu.
- **LUÔN** sử dụng `AppSpacing`, `AppRadius` và các Shared Widgets (`AppButton`, `AppCard`, `AppTextField`, `AppProgressBar`, v.v.) trong `lib/shared/widgets/`.
- **LUÔN** hiện thực đầy đủ 3 trạng thái `loading`, `empty`, `error` cho mọi màn hình lấy dữ liệu bất đồng bộ; thông báo lỗi phải viết bằng ngôn ngữ tự nhiên cho người dùng.
- **LUÔN** kiểm thử giao diện ở cả **Light mode**, **Dark mode**, khung hình **Mobile (`< 600dp`)** và **Web Desktop (`> 1024dp`)** trước khi tạo PR.
- **LUÔN** có phương án UI fallback hợp lệ trên Web cho các tính năng phần cứng (ví dụ: không có Camera/Biometric thì hiển thị thông báo rõ ràng hoặc chuyển sang nhập liệu/tải ảnh thủ công, không crash).

### Cấm làm (Don't)

- **CẤM** hardcode mã màu (như `Color(0xFF...)`, `Colors.red`, `Colors.grey`) trực tiếp bên trong `lib/features/`.
- **CẤM** hardcode `fontSize`, `EdgeInsets` số lẻ ngoài thang `4/8/12/16/24/32` hoặc `BorderRadius` tự phát trong từng màn hình feature.
- **CẤM** tự ý tạo widget nút bấm, ô nhập liệu, dialog hay thanh tiến độ riêng lẻ trong `lib/features/` thay thế cho Shared Widgets.
- **CẤM** chỉ dùng màu để phân biệt thu/chi hoặc vượt ngân sách; bắt buộc kết hợp dấu (`+`/`-`), nhãn phần trăm hoặc icon.
- **CẤM** hiển thị raw exception, mã lỗi nội bộ hay stack trace lên `AppErrorView` hoặc `AppSnackbar`.
- **CẤM** để màn hình trắng trơn khi đang tải dữ liệu hoặc để `Text` số tiền bị xuống dòng/cắt số gây hiểu nhầm giá trị.

---

## 9. Cấu trúc File sẽ sinh ở bước sau

Danh sách đường dẫn dự kiến cho tầng Theme và Shared Widgets (chưa tạo code ở bước tài liệu này):

### 9.1. Thư mục `lib/core/theme/`

- `lib/core/theme/app_colors.dart` — Bảng màu Light/Dark, màu ngữ nghĩa (`income`, `expense`, `transfer`, `warning`, `danger`, `success`) và palette 12 màu danh mục/biểu đồ dưới dạng `ThemeExtension`.
- `lib/core/theme/app_typography.dart` — Cấu hình font `Be Vietnam Pro`, thang `TextTheme` đầy đủ 15 mức và helper style cho `tabular figures`.
- `lib/core/theme/app_spacing.dart` — Hằng số khoảng cách (`4/8/12/16/24/32`), bo góc (`small/medium/large/full`), elevation và ngưỡng responsive breakpoints.
- `lib/core/theme/app_theme.dart` — Lắp ráp `ThemeData` cho `lightTheme` và `darkTheme` (Material 3) dùng trong `MaterialApp.router`.

### 9.2. Thư mục `lib/shared/widgets/`

- `lib/shared/widgets/app_button.dart` — `AppButton` (các biến thể `primary`, `secondary`, `text`, `danger` và trạng thái `loading`/`disabled`).
- `lib/shared/widgets/app_card.dart` — `AppCard`.
- `lib/shared/widgets/app_text_field.dart` — `AppTextField`.
- `lib/shared/widgets/app_amount_field.dart` — `AppAmountField` (định dạng số tiền VND, `tabular figures`).
- `lib/shared/widgets/app_bottom_nav.dart` — `AppBottomNav` (tự chuyển đổi `BottomNavigation` / `NavigationRail` theo breakpoint).
- `lib/shared/widgets/app_empty_state.dart` — `AppEmptyState`.
- `lib/shared/widgets/app_loading.dart` — `AppLoading` (inline, overlay, skeleton).
- `lib/shared/widgets/app_error_view.dart` — `AppErrorView` (fullPage, banner, nút thử lại).
- `lib/shared/widgets/app_section_header.dart` — `AppSectionHeader`.
- `lib/shared/widgets/transaction_tile.dart` — `TransactionTile`.
- `lib/shared/widgets/category_icon.dart` — `CategoryIcon` và ánh xạ 10 danh mục mặc định.
- `lib/shared/widgets/app_progress_bar.dart` — `AppProgressBar` (đổi màu theo mốc `< 80%`, `80% – < 100%`, `>= 100%`).
- `lib/shared/widgets/app_snackbar.dart` — `AppSnackbar`.
- `lib/shared/widgets/app_dialog.dart` — `AppDialog`.
- `lib/shared/widgets/widgets.dart` — Barrel file export toàn bộ Shared Widgets.

---

## Changelog

- **1.0.0** (`2026-12-20`): Khởi tạo tài liệu chuẩn Design System SpendWise (Material 3, Light/Dark mode, WCAG AA verified, Typography `Be Vietnam Pro`, hệ thống token Spacing/Radius/Elevation, Responsive Android + Web, đặc tả 14 Shared Widgets, bảng icon Material Symbols cho 10 danh mục mặc định và cấu trúc file dự kiến).

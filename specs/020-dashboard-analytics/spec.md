# Feature Specification: Dashboard Tổng quan & Thống kê Biểu đồ

**Feature Branch**: `feat/kien-dashboard-analytics`

**Spec Directory**: `specs/020-dashboard-analytics`

**Created**: 2026-12-23

**Status**: Draft (Clarified — Ready for Planning)

**Input**: Module `020-dashboard-analytics` của SpendWise — xây dựng tab **Tổng quan** (Dashboard tổng số dư, thu/chi tháng hiện tại, chênh lệch thu-chi, thẻ các ví, nút nhập nhanh, giao dịch gần đây 5–10 mục kèm "Xem tất cả") và tab **Thống kê** (chọn Tuần/Tháng/Năm kèm kỳ trước/kỳ sau, Pie chart cơ cấu chi/thu theo danh mục có chạm xem tiền & phần trăm + chú giải, Bar chart thu/chi theo ngày/tuần/tháng, Line chart xu hướng, Top 5 khoản chi lớn nhất của kỳ). Dùng lại provider sẵn có từ module `010` và `011`; hỗ trợ Light/Dark, responsive Mobile/Web, offline và Guest.

---

## Clarifications

### Session 2026-12-23

*(Chạy tự động không dừng hỏi — đã chọn phương án đề xuất hợp lý nhất theo Hiến pháp, `MASTER.md` và hợp đồng `010`/`011`.)*

- **Q**: Cách lấy cơ cấu danh mục cho chế độ **Thu** trên Pie chart khi module `011` hiện chỉ có hàm tổng hợp `expense`?
  → **A**: **Phương án A (Recommended)** — Bổ sung tối thiểu, không phá vỡ tương thích ngược vào module `011`: tổng quát hóa hàm tổng hợp theo `type` (`aggregateCategoryTotalsByType`), thêm `watchCategoryTotals(type)` trong `TransactionRepository`/`DriftTransactionRepository` (giữ `watchExpenseTotalsByCategory` ủy quyền sang hàm mới) và xuất thêm provider `categoryIncomeTotalsProvider(DateRangeQuery)`. Không viết lại logic tổng hợp giao dịch trong `020`.
- **Q**: Khi một kỳ có nhiều hơn 6 danh mục phát sinh giao dịch, Pie chart xử lý các lát nhỏ thế nào để tránh rối nhãn?
  → **A**: **Phương án A (Recommended)** — Hiển thị tối đa **5 danh mục lớn nhất** dưới dạng lát riêng; các danh mục từ thứ 6 trở đi gộp thành lát `"Khác (N danh mục)"` dùng màu `cat12` (`slate`). Phần chú giải bên dưới vẫn hiển thị đầy đủ danh sách kèm số tiền và tỷ lệ phần trăm (`%`). Nếu kỳ có `<= 6` danh mục thì hiển thị nguyên bản từng danh mục.
- **Q**: Quy ước khoảng thời gian Tuần / Tháng / Năm, độ chi tiết trục X cho Bar/Line chart, các mốc không có giao dịch và điều hướng kỳ tương lai như thế nào?
  → **A**: **Phương án A (Recommended)** —
  - `Tuần`: Thứ 2 `00:00:00` → Chủ nhật `23:59:59` (giờ địa phương); cả Bar và Line gom theo **ngày** (7 mốc `T2`–`CN`).
  - `Tháng`: Ngày `01` → ngày cuối tháng (giờ địa phương); Bar gom theo **tuần** trong tháng (4–6 mốc), Line gom theo **ngày** trong tháng (28–31 mốc) để thể hiện rõ xu hướng.
  - `Năm`: `01/01` → `31/12` (giờ địa phương); cả Bar và Line gom theo **tháng** (12 mốc `T1`–`T12`).
  - Các mốc không có giao dịch trong kỳ **được điền `0`** ở tầng chuẩn bị dữ liệu biểu đồ để trục X liên tục; khóa nút **Kỳ sau** khi đang đứng ở kỳ hiện tại (không xem kỳ tương lai).
- **Q**: Dashboard hiển thị bao nhiêu giao dịch gần đây, cách hiển thị khu vực thẻ ví và có chế độ ẩn số dư (`•••••• ₫`) hay không?
  → **A**: **Phương án A (Recommended)** — Mặc định hiển thị **7 giao dịch gần đây** (trong khoảng yêu cầu 5–10 mục) kèm nút `"Xem tất cả"` dẫn sang tab Giao dịch (`/transactions`). Khu vực **Thẻ các ví** hiển thị các ví đang hoạt động (cuộn ngang trên Mobile, lưới nhiều cột trên màn rộng) kèm nút `"Quản lý ví"` dẫn sang `/wallets`; chạm vào một thẻ ví mở `/wallets`. Card Tổng số dư hỗ trợ nút mắt ẩn/hiện số dư (`•••••• ₫`) theo chuẩn `MASTER.md` mục 3.3 (lưu trạng thái tạm trong phiên, không đổi DB).
- **Q**: Định dạng nhãn số tiền trên trục Y biểu đồ và cách lấy màu cho từng lát Pie chart?
  → **A**: **Phương án A (Recommended)** — Toàn bộ KPI, tooltip, chú giải, Top 5 và danh sách giao dịch hiển thị đầy đủ VND nguyên kèm dấu phân tách hàng nghìn (`1.250.000 ₫`). Riêng nhãn trục Y biểu đồ cho phép rút gọn có kiểm soát (`0`, `500k`, `1,2 tr`, `1,5 tỷ`) để không tràn trục. Màu lát Pie chart ánh xạ từ màu danh mục trong hệ palette 12 màu Light/Dark của thiết kế (fallback xoay vòng theo index); màu Bar/Line dùng token ngữ nghĩa `income` (Thu), `expense` (Chi) và `primary` (chênh lệch/xu hướng ròng nếu hiển thị).

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Dashboard Tổng quan tài chính hàng ngày (Priority: P1) 🎯 MVP

Người dùng mở ứng dụng và xem ngay tab **Tổng quan**: tổng số dư tất cả ví đang hoạt động, tổng thu và tổng chi của **tháng hiện tại**, chênh lệch thu–chi trong tháng, danh sách thẻ các ví đang hoạt động, nút nhập nhanh giao dịch và 7 giao dịch gần đây nhất kèm liên kết `"Xem tất cả"`. Người dùng cũng có thể bấm nút mắt để ẩn/hiện số dư khi mở ứng dụng ở nơi công cộng.

**Why this priority**: Đây là màn hình mặc định khi mở SpendWise, cung cấp bức tranh tài chính tức thời và là điểm vào chính để nhập nhanh giao dịch mà người dùng mở hàng ngày.

**Independent Test**: Tạo ít nhất 2 ví đang hoạt động và vài giao dịch Chi/Thu/Chuyển khoản trong tháng hiện tại (ở chế độ Guest offline). Mở tab **Tổng quan** → kiểm chứng tổng tài sản bằng tổng số dư các ví đang hoạt động, thu/chi tháng không tính chuyển khoản, chênh lệch = thu − chi, danh sách ví đúng, chạm nút nhập nhanh mở được màn tạo giao dịch, chạm giao dịch mở được chi tiết, chạm `"Xem tất cả"` mở được tab Giao dịch.

**Acceptance Scenarios**:

1. **Given** người dùng có 2 ví đang hoạt động (`Tiền mặt`: `1.000.000 ₫`, `Ngân hàng`: `4.000.000 ₫`) và 1 ví đã lưu trữ (`500.000 ₫`), **When** mở tab Tổng quan, **Then** Tổng số dư hiển thị đúng `5.000.000 ₫` (không cộng ví đã lưu trữ), khu vực Thẻ các ví chỉ hiển thị 2 ví đang hoạt động.
2. **Given** tháng hiện tại có Thu `10.000.000 ₫`, Chi `3.500.000 ₫` và Chuyển khoản nội bộ `2.000.000 ₫`, **When** mở tab Tổng quan, **Then** Thu tháng hiện `+10.000.000 ₫`, Chi tháng hiện `-3.500.000 ₫`, Chênh lệch thu–chi hiện `+6.500.000 ₫` (chuyển khoản hoàn toàn không bị cộng vào thu hay chi).
3. **Given** người dùng đang ở tab Tổng quan với 12 giao dịch, **When** cuộn đến khối Giao dịch gần đây, **Then** hiển thị đúng 7 giao dịch mới nhất kèm nút `"Xem tất cả"`; chạm 1 giao dịch mở chi tiết giao dịch đó; chạm `"Xem tất cả"` chuyển sang tab Giao dịch.
4. **Given** người dùng chạm nút ẩn số dư trên card Tổng số dư, **When** chế độ riêng tư được bật, **Then** Tổng số dư, số dư từng thẻ ví và KPI Thu/Chi/Chênh lệch đổi sang dạng ẩn `•••••• ₫`; chạm lại sẽ hiện đầy đủ số tiền.
5. **Given** người dùng chạm nút nhập nhanh giao dịch (FAB hoặc CTA trên Tổng quan), **When** màn tạo giao dịch mở ra và người dùng lưu một khoản Chi mới, **Then** quay lại Tổng quan thấy Tổng số dư, Chi tháng, Chênh lệch và danh sách Giao dịch gần đây tự động cập nhật ngay lập tức.
6. **Given** người dùng chưa có giao dịch nào (hoặc chưa có ví nào), **When** mở tab Tổng quan, **Then** hiển thị khối trạng thái rỗng thân thiện hướng dẫn thêm giao dịch đầu tiên (hoặc tạo ví đầu tiên) kèm nút hành động rõ ràng, không hiện số `NaN` hay màn hình trắng.

---

### User Story 2 - Chọn kỳ thời gian & Biểu đồ tròn cơ cấu Chi/Thu (Priority: P1)

Người dùng mở tab **Thống kê**, chọn loại kỳ **Tuần / Tháng / Năm**, bấm **Kỳ trước** hoặc **Kỳ sau** để xem các giai đoạn khác nhau (không vượt quá kỳ hiện tại), và xem biểu đồ tròn (**Pie/Donut chart**) thể hiện cơ cấu theo danh mục. Người dùng có thể chuyển đổi qua lại giữa **Chi** và **Thu**, chạm vào một lát cắt (hoặc mục chú giải) để xem số tiền và phần trăm chính xác.

**Why this priority**: Cơ cấu chi/thu theo danh mục và điều hướng kỳ thời gian là lõi phân tích giúp người dùng nhận biết tiền đang đi đâu và đến từ đâu.

**Independent Test**: Tạo dữ liệu Chi (7 danh mục) và Thu (2 danh mục) ở tháng hiện tại và tháng trước. Mở tab **Thống kê** → kiểm chứng chuyển đổi `Tuần`/`Tháng`/`Năm`, bấm `Kỳ trước`/`Kỳ sau` (kiểm chứng nút `Kỳ sau` bị khóa ở kỳ hiện tại), Pie chart gộp nhóm > 6 danh mục thành 5 danh mục lớn nhất + `"Khác (N danh mục)"`, chạm lát cắt/chú giải hiển thị đúng số tiền VND và `%`, chuyển sang tab **Thu** cập nhật đúng cơ cấu thu nhập.

**Acceptance Scenarios**:

1. **Given** người dùng mở tab Thống kê lần đầu, **When** màn hình tải xong, **Then** mặc định chọn kỳ **Tháng** hiện tại, chế độ **Chi**, nút **Kỳ sau** ở trạng thái không thể bấm.
2. **Given** người dùng bấm nút **Kỳ trước** ở chế độ `Tháng` (`12/2026`), **When** dữ liệu cập nhật, **Then** nhãn kỳ đổi thành `11/2026`, nút **Kỳ sau** được mở khóa, và toàn bộ số liệu/biểu đồ cập nhật theo tháng `11/2026`.
3. **Given** kỳ hiện tại có Chi `1.000.000 ₫` ở `Ăn uống` và `1.000.000 ₫` ở `Di chuyển` (cùng 1 chuyển khoản `5.000.000 ₫`), **When** xem Pie chart chế độ Chi, **Then** biểu đồ chỉ tính 2 khoản Chi (`50,0%` mỗi danh mục, tổng `2.000.000 ₫`), không tính chuyển khoản.
4. **Given** kỳ hiện tại có 7 danh mục Chi khác nhau, **When** xem Pie chart, **Then** hiển thị 5 danh mục lớn nhất thành 5 lát riêng và gộp 2 danh mục còn lại thành lát `"Khác (2 danh mục)"`; chú giải bên dưới vẫn hiển thị đầy đủ cả 7 danh mục kèm số tiền và `%` (tổng `%` làm tròn hiển thị nhất quán).
5. **Given** người dùng chạm vào một lát cắt trên Pie chart (hoặc một dòng trong chú giải), **When** lát được chọn, **Then** lát nổi bật hơn và hiển thị rõ tên danh mục, số tiền VND nguyên và tỷ lệ `%`.
6. **Given** người dùng chuyển bộ chọn Pie chart từ **Chi** sang **Thu**, **When** dữ liệu cập nhật, **Then** Pie chart và chú giải chuyển sang cơ cấu các danh mục Thu của đúng kỳ đang chọn; nếu kỳ không có Thu thì hiện trạng thái rỗng riêng cho khối này mà không crash.
7. **Given** một danh mục đã bị lưu trữ nhưng vẫn có giao dịch trong kỳ đang xem, **When** hiển thị Pie chart và chú giải, **Then** vẫn hiển thị đúng tên và màu của danh mục đó (không bị mất hoặc hiện ID thô).

---

### User Story 3 - Biểu đồ cột Thu/Chi, Biểu đồ đường xu hướng & Top 5 khoản chi (Priority: P2)

Trên tab **Thống kê**, cùng kỳ **Tuần / Tháng / Năm** đang chọn, người dùng xem được:
- **Bar chart** so sánh **Thu** và **Chi** theo từng mốc trong kỳ (ngày cho Tuần, tuần cho Tháng, tháng cho Năm).
- **Line chart** thể hiện xu hướng **Thu** và **Chi** qua các mốc liên tiếp trong kỳ (ngày cho Tuần/Tháng, tháng cho Năm).
- **Top 5 khoản chi lớn nhất** trong kỳ (chỉ tính khoản Chi, không tính Chuyển khoản), chạm vào một khoản chi mở màn hình chi tiết giao dịch.

**Why this priority**: Kết hợp Bar/Line chart và Top 5 giúp người dùng phát hiện xu hướng tăng/giảm theo thời gian và xác định ngay khoản chi bất thường lớn nhất.

**Independent Test**: Tạo các giao dịch rải rác nhiều ngày/tuần/tháng (kể cả khoảng ngày trống không có giao dịch và khoản chuyển khoản lớn). Kiểm chứng Bar chart và Line chart điền `0` đúng các mốc trống, nhãn trục Y rút gọn rõ ràng, chạm điểm/cột hiện tooltip số tiền đầy đủ, chuyển khoản lớn không lọt vào Top 5 và Top 5 sắp xếp giảm dần theo số tiền.

**Acceptance Scenarios**:

1. **Given** người dùng chọn kỳ `Tuần` có giao dịch vào Thứ 2 và Thứ 6, **When** xem Bar chart và Line chart, **Then** trục X có đủ 7 mốc liên tiếp `T2` → `CN`; các ngày Thứ 3, 4, 5, 7 có giá trị `0`.
2. **Given** người dùng chọn kỳ `Tháng`, **When** xem Bar chart và Line chart, **Then** Bar chart hiển thị các cột nhóm Thu/Chi theo từng tuần trong tháng (4–6 mốc), còn Line chart hiển thị xu hướng Thu và Chi liên tục theo từng ngày trong tháng.
3. **Given** người dùng chọn kỳ `Năm`, **When** xem Bar chart và Line chart, **Then** cả hai biểu đồ hiển thị đủ 12 mốc `T1` → `T12`.
4. **Given** người dùng chạm (hoặc di chuột trên Web) vào một cột Bar chart hoặc điểm Line chart, **When** tương tác xảy ra, **Then** hiển thị tooltip với tên mốc, số tiền Thu đầy đủ và số tiền Chi đầy đủ.
5. **Given** trong kỳ có 8 khoản Chi và 1 khoản Chuyển khoản lớn hơn tất cả khoản Chi, **When** xem khối **Top 5 khoản chi lớn nhất**, **Then** hiển thị đúng 5 khoản Chi có số tiền lớn nhất theo thứ tự giảm dần (không chứa Chuyển khoản); chạm một dòng mở chi tiết giao dịch đó.
6. **Given** kỳ đang chọn không có giao dịch nào, **When** xem tab Thống kê, **Then** hiển thị trạng thái rỗng rõ ràng hướng dẫn người dùng thêm giao dịch hoặc chuyển sang kỳ trước (các biểu đồ không crash hay vẽ trục lỗi `NaN`).

---

### User Story 4 - Giao diện Light/Dark, Responsive Android/Web, Offline & Xử lý lỗi (Priority: P2)

Người dùng trải nghiệm cả tab **Tổng quan** và tab **Thống kê** mượt mà ở cả Light mode và Dark mode, trên màn hình điện thoại (1 cột) lẫn Web rộng/tablet (nhiều cột, căn giữa), hoạt động đầy đủ khi mất mạng (offline) và ở chế độ Guest, và luôn có trạng thái loading/empty/error rõ ràng.

**Why this priority**: Đảm bảo đạt chuẩn Hiến pháp (Nguyên tắc II, IV, V) và yêu cầu bảo vệ đồ án trên cả Android lẫn Web.

**Independent Test**: Bật/tắt Light/Dark mode, kiểm tra khung hình `< 600dp` (Mobile), `600–1024dp` (Tablet) và `> 1024dp` (Desktop Web) với dữ liệu lớn (số tiền hàng tỷ `₫`, nhiều danh mục) và tắt mạng rồi tải lại trang.

**Acceptance Scenarios**:

1. **Given** thiết bị ở Light mode hoặc Dark mode, **When** mở Tổng quan và Thống kê, **Then** màu nền, thẻ, chữ, đường lưới trục, chú giải và toàn bộ 12 màu biểu đồ tự động chuyển theo theme đạt độ tương phản rõ ràng.
2. **Given** chiều rộng màn hình `< 600dp`, **When** xem Tổng quan và Thống kê, **Then** toàn bộ khối xếp thành 1 cột dọc, không tràn ngang, số tiền không bị cắt sai giá trị.
3. **Given** chiều rộng màn hình `>= 600dp` (Tablet/Web rộng), **When** xem Tổng quan và Thống kê, **Then** nội dung căn giữa (`maxWidth = 1120dp`) và bố trí lưới 2 cột hợp lý (ví dụ: KPI/Ví cạnh Giao dịch gần đây; Pie chart cạnh Top 5; Bar/Line chart thoáng ngang).
4. **Given** thiết bị mất mạng hoặc người dùng ở chế độ Guest, **When** mở và thao tác trên Tổng quan và Thống kê, **Then** dữ liệu đọc trực tiếp từ bộ nhớ cục bộ hoạt động bình thường không cần kết nối mạng.
5. **Given** luồng dữ liệu đang tải hoặc phát sinh lỗi đọc cục bộ, **When** render màn hình, **Then** hiển thị trạng thái loading hoặc giao diện lỗi thân thiện kèm nút **Thử lại** (không hiện stack trace hay lỗi kỹ thuật thô).

---

### Edge Cases

- **Chưa có ví nào (người dùng mới tinh)**: Tổng số dư hiển thị `0 ₫`; khu vực Thẻ các ví và trạng thái rỗng hướng dẫn tạo ví đầu tiên kèm nút sang `/wallets/new`.
- **Đã có ví nhưng chưa có giao dịch nào**: Tổng số dư hiển thị đúng tổng `initial_balance` của các ví đang hoạt động; KPI Thu/Chi/Chênh lệch đều là `0 ₫`; khối Giao dịch gần đây và tab Thống kê hiển thị hướng dẫn thêm giao dịch đầu tiên kèm nút mở màn tạo giao dịch.
- **Số dư âm**: Nếu ví hoặc tổng số dư âm, hiển thị dấu `-` sát trước số và dùng màu cảnh báo nguy hiểm (`danger`), không làm vỡ layout.
- **Chênh lệch thu–chi bằng `0` hoặc âm**: Nếu `thu == chi` → `0 ₫` (màu trung tính `onSurface`); nếu `thu > chi` → `+... ₫` (màu `income`); nếu `thu < chi` → `-... ₫` (màu `expense`).
- **Kỳ chỉ có Thu hoặc chỉ có Chi**: Pie chart chuyển qua tab không có dữ liệu phải hiển thị trạng thái rỗng riêng của tab đó; Bar/Line chart vẫn hiển thị bình thường series còn lại mà không lỗi.
- **Số tiền rất lớn (lên đến `999.999.999.999 ₫`)**: Card KPI/ví và dòng tiền không cắt mất chữ số; nhãn trục Y biểu đồ rút gọn chuẩn (`tr`, `tỷ`) và luôn giữ `maxY > 0` (tránh lỗi chia `0` hoặc interval `= 0` khi dữ liệu toàn `0`).
- **Múi giờ địa phương & biên tháng/năm**: Giao dịch lúc `23:55` ngày cuối tháng hoặc `00:05` ngày đầu tháng/đầu năm (local) phải rơi đúng vào kỳ tương ứng; tháng 2 năm nhuận (29 ngày) và năm không nhuận (28 ngày) tạo đủ số mốc ngày.
- **Danh mục đã lưu trữ hoặc đổi tên**: Lát Pie chart và Top 5 vẫn tra cứu từ map đầy đủ tất cả danh mục (gồm đã lưu trữ) để hiển thị đúng tên và màu, không hiện UUID.
- **Tất cả giao dịch trong kỳ đều là chuyển khoản**: Tổng thu = `0 ₫`, Tổng chi = `0 ₫`, Top 5 rỗng, Pie chart rỗng — hiển thị đúng trạng thái rỗng của phân tích thu/chi (không cộng chuyển khoản).
- **Tổng phần trăm Pie chart sau làm tròn**: Các tỷ lệ `%` tính từ số tiền nguyên `(amount / total) * 100`, hiển thị `1` chữ số thập phân (ví dụ `33,3%`, với `< 0,1%` hiển thị `<0,1%`) để dễ đọc và nhất quán.

---

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Tab **Tổng quan** (`/`) MUST hiển thị Tổng số dư tài sản (chỉ cộng các ví đang hoạt động), Tổng thu tháng hiện tại, Tổng chi tháng hiện tại và Chênh lệch thu–chi (`Thu - Chi`).
- **FR-002**: Tab **Tổng quan** MUST hiển thị danh sách **Thẻ các ví** đang hoạt động kèm số dư từng ví, nút `"Quản lý ví"` dẫn sang `/wallets`, và nút ẩn/hiện số dư (`•••••• ₫`).
- **FR-003**: Tab **Tổng quan** MUST cung cấp nút nhập nhanh mở màn hình tạo giao dịch (`/transactions/new`), hiển thị **7 giao dịch gần đây** (mặc định nằm trong khoảng 5–10 mục) kèm nút `"Xem tất cả"` dẫn sang tab Giao dịch (`/transactions`), và cho phép chạm vào từng giao dịch để mở màn chi tiết (`/transactions/:id`).
- **FR-004**: Tab **Thống kê** (`/statistics`) MUST cho phép chuyển đổi kỳ **Tuần / Tháng / Năm** và điều hướng **Kỳ trước / Kỳ sau**; MUST khóa nút **Kỳ sau** khi đang ở kỳ hiện tại.
- **FR-005**: Tab **Thống kê** MUST hiển thị **Pie/Donut chart** cơ cấu theo danh mục của kỳ đang chọn, có nút chuyển giữa **Chi** và **Thu**, chú giải kèm số tiền VND và tỷ lệ `%`, và tương tác chạm vào lát cắt hoặc chú giải để nổi bật và xem số tiền + `%`.
- **FR-006**: Khi một kỳ có `> 6` danh mục trong Pie chart, hệ thống MUST hiển thị Top 5 danh mục lớn nhất và gộp phần còn lại thành lát `"Khác (N danh mục)"` (dùng màu trung tính `cat12`), trong khi danh sách chú giải vẫn hiển thị đầy đủ tất cả danh mục.
- **FR-007**: Tab **Thống kê** MUST hiển thị **Bar chart** so sánh Thu và Chi trong kỳ (Tuần → theo ngày; Tháng → theo tuần; Năm → theo tháng) và **Line chart** thể hiện xu hướng Thu và Chi trong kỳ (Tuần → theo ngày; Tháng → theo ngày; Năm → theo tháng), tự động điền `0` cho các mốc trống và hỗ trợ tooltip khi chạm/di chuột.
- **FR-008**: Tab **Thống kê** MUST hiển thị **Top 5 khoản chi lớn nhất** trong kỳ (giảm dần theo số tiền, chỉ tính khoản Chi, chạm vào dòng để mở chi tiết giao dịch).
- **FR-009**: Mọi giao dịch **Chuyển khoản** và giao dịch đã **xóa mềm** MUST bị loại trừ khỏi Tổng thu, Tổng chi, Chênh lệch thu–chi, Pie chart, Bar chart, Line chart và Top 5 khoản chi.
- **FR-010**: Mọi giá trị tiền tệ MUST xử lý bằng số nguyên VND (`int`) và hiển thị qua `CurrencyFormatter` (`tabular figures`, có dấu `+`/`-` phù hợp ngữ nghĩa; riêng nhãn trục Y biểu đồ dùng dạng rút gọn hợp lệ `k`/`tr`/`tỷ`).
- **FR-011**: Hệ thống MUST tái sử dụng toàn bộ provider tổng hợp sẵn có từ `010` và `011`, và bổ sung không phá vỡ tương thích ngược hàm/provider tổng hợp danh mục **Thu** vào module `011` thay vì viết lại logic tổng hợp ở `020`.
- **FR-012**: Toàn bộ giao diện MUST hỗ trợ **Light mode**, **Dark mode**, responsive 1 cột (Mobile `< 600dp`) và nhiều cột căn giữa (Tablet/Desktop `>= 600dp`, `maxWidth = 1120dp`), sử dụng màu biểu đồ từ palette trong hệ thống thiết kế và tuyệt đối không hardcode mã màu trong tính năng.
- **FR-013**: Mọi khối dữ liệu bất đồng bộ trên Tổng quan và Thống kê MUST có đầy đủ trạng thái `loading`, `empty` (kèm hướng dẫn thêm giao dịch đầu tiên / chuyển kỳ) và `error` thân thiện kèm nút **Thử lại**; hoạt động hoàn toàn offline và ở chế độ Guest trên cả Android và Web.
- **FR-014**: Phạm vi module `020` **KHÔNG** bao gồm Ngân sách và Mục tiêu tiết kiệm (`021`), Export file và Split Bill (`022`), cũng như không thay đổi cấu trúc bảng dữ liệu cục bộ.

### Key Entities

- **AnalyticsPeriod**: Đại diện cho kỳ thống kê đang chọn (`type`: Tuần/Tháng/Năm, `anchorDate`: ngày đại diện, khoảng `[start, end]` theo giờ địa phương, nhãn hiển thị, cờ `canGoNext`).
- **CategoryPieSlice**: Lát dữ liệu chuẩn hóa cho biểu đồ tròn (`categoryId` hoặc cờ gộp nhóm `isOtherGroup`, `label`, `amount`, `percentage`, `transactionCount`, `colorHex`/`paletteIndex`, `iconKey`).
- **ChartSeriesPoint**: Một mốc thời gian liên tục (đã điền `0` cho kỳ trống) trên trục X của Bar chart và Line chart (`periodStart`, `axisLabel`, `tooltipLabel`, `income`, `expense`).
- **DashboardOverviewState**: Trạng thái kết hợp hiển thị trên tab Tổng quan (tổng tài sản, thu/chi/chênh lệch tháng hiện tại, danh sách ví active, 7 giao dịch gần đây, cờ ẩn số dư).

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Số liệu Tổng số dư, Thu tháng, Chi tháng, Chênh lệch thu–chi và các lát Pie/Bar/Line trên cả hai tab khớp **100%** với dữ liệu giao dịch thực tế (sai lệch `0 ₫`, 0% trường hợp cộng nhầm chuyển khoản hoặc bản ghi đã xóa mềm).
- **SC-002**: Người dùng mới mở app (hoặc chưa có dữ liệu) có thể bắt đầu tạo giao dịch đầu tiên trong **1 lần chạm** từ tab Tổng quan hoặc tab Thống kê.
- **SC-003**: Toàn bộ chuyển đổi kỳ (`Tuần`/`Tháng`/`Năm`, `Kỳ trước`/`Kỳ sau`) và chuyển đổi `Chi`/`Thu` trên Pie chart cập nhật trực quan trong dưới **500ms** với dữ liệu phổ thông (hàng trăm đến ~2.000 giao dịch).
- **SC-004**: 100% thành phần giao diện hiển thị sạch không lỗi tràn/cắt số tiền ở cả **Light mode**, **Dark mode**, khung hình **Mobile (`< 600dp`)** và **Web Desktop (`> 1024dp`)**.
- **SC-005**: Ứng dụng chạy hoàn chỉnh cả 2 tab trong chế độ **offline / Guest** mà không phát sinh exception hay màn hình trắng ở mọi kịch bản rỗng/lỗi.

---

## Assumptions

- Module `010-wallets-categories` và `011-transactions-search-filter` đã hoàn tất và cung cấp đầy đủ các provider công khai theo hợp đồng.
- Team Lead đã phê duyệt thêm duy nhất package **`fl_chart`** cho module `020-dashboard-analytics`.
- Trạng thái ẩn/hiện số dư (`•••••• ₫`) ở `020` chỉ lưu tạm trong bộ nhớ phiên; việc lưu cài đặt lâu dài xuống `app_settings` sẽ thực hiện ở module cài đặt nâng cao (`022`).
- Định dạng mặc định là VND (`vi_VN`), múi giờ địa phương của thiết bị, tuần bắt đầu vào Thứ 2.
- Biểu đồ sử dụng được trên cả Android (chạm) và Web (click/hover) thông qua hỗ trợ tương tác sẵn có của thư viện biểu đồ đã duyệt.

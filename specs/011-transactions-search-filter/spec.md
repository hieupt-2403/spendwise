# Feature Specification: Quản lý Giao dịch Thu / Chi / Chuyển khoản và Tìm kiếm, Lọc

**Feature Branch**: `feat/hieu-transactions-search-filter`

**Created**: 2026-12-23

**Status**: Draft

**Input**: User description: "Tạo spec cho tính năng 'Quản lý Giao dịch Thu / Chi / Chuyển khoản và Tìm kiếm, Lọc' của app SpendWise (specs/011-transactions-search-filter, dải số của Hiếu). Yêu cầu: Giao dịch Chi/Thu (thêm/sửa/xóa mềm, VND nguyên > 0, ví, danh mục đúng loại, ngày giờ mặc định hiện tại cho chọn quá khứ, ghi chú tùy chọn, bàn phím số tùy chỉnh/gợi ý nhanh mức tiền, mặc định chọn ví & danh mục dùng gần nhất, ẩn ví/danh mục đã lưu trữ khi tạo mới nhưng giao dịch cũ vẫn hiển thị đúng); Chuyển khoản nội bộ (2 ví khác nhau, không danh mục, không tính thu/chi, tổng tài sản không đổi); Đính kèm ghi chú & 1 ảnh hóa đơn tùy chọn (fallback chọn ảnh từ máy trên Web/không camera); Danh sách giao dịch nhóm theo ngày kèm tổng thu/chi ngày, TransactionTile, cuộn mượt hàng nghìn bản ghi; Chi tiết giao dịch (Sửa/Xóa có xác nhận); Tìm kiếm (ghi chú + tên danh mục, không phân biệt hoa thường & dấu tiếng Việt) và lọc đa điều kiện (khoảng ngày, loại, ví, danh mục, khoảng số tiền) kèm chip lọc, nút xóa tất cả, tổng thu/chi kết quả lọc, 2 trạng thái rỗng riêng; loading/empty/error; offline/Guest; Android & Web."

## Clarifications

### Session 2026-12-23

- Q: Khi sửa một giao dịch đã lưu có cho đổi loại giao dịch (`Chi` / `Thu` / `Chuyển khoản`) không? → A: Khóa cố định cả 3 loại (`Chi` / `Thu` / `Chuyển khoản`) khi sửa; chỉ cho sửa số tiền, ví, danh mục (cùng loại), ngày giờ, ghi chú và ảnh. Muốn đổi loại thì xóa và tạo lại.
- Q: Quy tắc ngày giờ tương lai, múi giờ lưu trữ và độ dài ghi chú tối đa? → A: Lưu UTC, hiển thị theo múi giờ thiết bị; cho chọn ngày quá khứ nhưng không cho chọn ngày tương lai quá hôm nay (giao dịch hẹn trước thuộc `012`); ghi chú tối đa `200` ký tự.
- Q: Cấu hình phân trang, debounce tìm kiếm, hiển thị tổng hợp và lưu bộ lọc? → A: Tải theo trang `30` mục/lần (cuộn vô hạn mượt), debounce tìm kiếm `300ms`, hiển thị tổng thu + tổng chi + số lượng giao dịch khớp bộ lọc, và không lưu bộ lọc giữa các lần mở app.
- Q: Giá trị mặc định khi chưa có giao dịch gần nhất và xử lý khi chuyển khoản làm ví nguồn âm? → A: Mặc định chọn ví đang hoạt động đầu tiên và danh mục `"Khác"` cùng loại (nếu chưa có giao dịch gần nhất cùng loại hoặc mục cũ đã lưu trữ); chuyển khoản cho phép ví nguồn xuống số dư âm (chỉ cảnh báo màu `danger`, không chặn giao dịch).
- Q: Chính sách lưu trữ & nén ảnh đính kèm hóa đơn và quyết định package chọn ảnh? → A: Tối đa `1` ảnh mỗi giao dịch, nén xuống khoảng `1280px` cạnh dài trước khi lưu cục bộ và chỉ lưu đường dẫn trong cột `attachment_path`; trên Web/không camera cho chọn ảnh từ máy không crash; việc có thêm package chọn ảnh hay không sẽ để `/speckit-plan` quyết định và ghi vào mục "Đề xuất cần Team Lead duyệt".

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Thêm, sửa, xóa mềm giao dịch Chi và Thu (Priority: P1)

Người dùng mở tab **Giao dịch** và thêm nhanh một khoản chi hoặc thu mới với số tiền (số nguyên VND, lớn hơn `0`), ví đang hoạt động, danh mục đúng loại (Chi hoặc Thu), ngày giờ phát sinh (mặc định là thời điểm hiện tại, cho phép chọn ngày quá khứ) và ghi chú tùy chọn. Màn hình nhập hỗ trợ bàn phím số thuận tiện kèm các nút gợi ý nhanh mức tiền thường dùng (ví dụ `+10.000`, `+50.000`, `+100.000`). Hệ thống tự động chọn sẵn ví và danh mục dùng gần nhất để rút ngắn thao tác. Khi người dùng sửa hoặc xóa mềm giao dịch, số dư ví và tổng tài sản tự động cập nhật chính xác ngay lập tức.

**Why this priority**: Ghi chép thu/chi hằng ngày là giá trị cốt lõi nhất của SpendWise. Hoàn thành riêng luồng này đã tạo ra MVP sử dụng được ngay cùng module `010`.

**Independent Test**: Ở chế độ Khách (Guest) và ngoại tuyến (offline), tạo 1 ví và dùng danh mục mặc định từ `010`, thêm giao dịch chi đầu tiên, thêm khoản thu, sửa số tiền, xóa mềm giao dịch và kiểm tra số dư ví + tổng tài sản tự cập nhật khớp tuyệt đối.

**Acceptance Scenarios**:

1. **Given** người dùng có ví `"Ví tiền mặt"` số dư `1.000.000 ₫` và chưa có giao dịch nào, **When** người dùng thêm giao dịch **Chi** đầu tiên `50.000 ₫` (danh mục `"Ăn uống"`, ngày hôm nay), **Then** giao dịch xuất hiện trong danh sách, số dư `"Ví tiền mặt"` tự động giảm còn `950.000 ₫` và tổng tài sản giảm đúng `50.000 ₫`.
2. **Given** người dùng đang ở biểu mẫu thêm giao dịch **Thu**, **When** người dùng nhập `2.000.000 ₫` vào ví `"Ngân hàng"` (danh mục `"Lương"`) và lưu, **Then** giao dịch được lưu với dấu `+`, màu ngữ nghĩa thu (`income`), số dư `"Ngân hàng"` tăng thêm `2.000.000 ₫` và tổng tài sản tăng tương ứng.
3. **Given** giao dịch **Chi** `"Ăn trưa"` có số tiền `50.000 ₫` trên `"Ví tiền mặt"`, **When** người dùng mở chi tiết, chọn **Sửa**, đổi số tiền thành `80.000 ₫` rồi lưu, **Then** danh sách hiển thị `-80.000 ₫` và số dư `"Ví tiền mặt"` tự động giảm thêm `30.000 ₫` (phản ánh chênh lệch chính xác).
4. **Given** giao dịch **Chi** `80.000 ₫` trên `"Ví tiền mặt"`, **When** người dùng chọn **Xóa** trong màn hình chi tiết và xác nhận trên hộp thoại, **Then** giao dịch biến mất khỏi danh sách (xóa mềm), số dư `"Ví tiền mặt"` tự động hoàn lại `80.000 ₫` và tổng tài sản tăng lại `80.000 ₫`.
5. **Given** người dùng mở biểu mẫu tạo hoặc sửa giao dịch, **When** người dùng nhập số tiền bằng `0`, số âm (ví dụ `-20.000`) hoặc để trống ô số tiền rồi nhấn lưu, **Then** hệ thống từ chối lưu và hiển thị thông báo lỗi tiếng Việt rõ ràng rằng số tiền phải lớn hơn `0`.
6. **Given** người dùng muốn ghi bù một khoản chi hôm qua hoặc tháng trước, **When** người dùng chọn ngày quá khứ trên bộ chọn ngày giờ rồi lưu, **Then** giao dịch được lưu đúng ngày giờ đã chọn và hiển thị đúng dưới nhóm ngày tương ứng.
7. **Given** ví `"MoMo cũ"` hoặc danh mục `"Cà phê cũ"` đã bị lưu trữ (archive) bên module `010`, **When** người dùng mở biểu mẫu tạo giao dịch mới, **Then** `"MoMo cũ"` và `"Cà phê cũ"` không xuất hiện trong danh sách lựa chọn; tuy nhiên các giao dịch cũ thuộc chúng vẫn hiển thị đúng tên, biểu tượng, màu sắc khi xem danh sách, chi tiết và mở màn hình sửa.
8. **Given** người dùng vừa lưu thành công một giao dịch chi trên `"MB Bank"` với danh mục `"Di chuyển"`, **When** người dùng mở lại biểu mẫu tạo giao dịch chi mới, **Then** hệ thống tự động chọn sẵn `"MB Bank"` và `"Di chuyển"` (nếu chúng chưa bị lưu trữ).
9. **Given** người dùng nhập số tiền nhanh trên màn hình tạo giao dịch, **When** người dùng bấm nút gợi ý `+50.000` hai lần liên tiếp từ mức `0`, **Then** giá trị số tiền tự động tăng thành `100.000 ₫` và định dạng chuẩn dấu chấm hàng nghìn.

---

### User Story 2 - Chuyển khoản nội bộ giữa hai ví (Priority: P1)

Người dùng chuyển tiền giữa hai ví đang hoạt động của chính mình (ví dụ rút tiền từ Ngân hàng về Tiền mặt hoặc nạp vào Ví điện tử). Giao dịch chuyển khoản không gắn danh mục, không được tính vào tổng thu hay tổng chi hằng ngày/kết quả lọc, làm giảm số dư ví nguồn và tăng số dư ví đích cùng một số tiền nên tổng tài sản giữ nguyên.

**Why this priority**: Rất phổ biến trong quản lý đa ví thực tế; nếu thiếu sẽ khiến người dùng ghi sai thành một khoản chi và một khoản thu làm sai lệch báo cáo.

**Independent Test**: Tạo 2 ví (`Ngân hàng` và `Tiền mặt`), thực hiện chuyển khoản nội bộ, xác nhận số dư 2 ví đổi đúng và tổng tài sản không đổi, thử chuyển khoản cùng 1 ví (phải bị chặn), thử xóa giao dịch chuyển khoản (cả 2 ví hoàn lại đúng).

**Acceptance Scenarios**:

1. **Given** `"Ngân hàng"` có `5.000.000 ₫` và `"Tiền mặt"` có `500.000 ₫` (tổng tài sản `5.500.000 ₫`), **When** người dùng tạo giao dịch **Chuyển khoản** `1.000.000 ₫` từ `"Ngân hàng"` sang `"Tiền mặt"`, **Then** `"Ngân hàng"` còn `4.000.000 ₫`, `"Tiền mặt"` thành `1.500.000 ₫`, tổng tài sản vẫn là `5.500.000 ₫`, giao dịch không có danh mục và không làm tăng tổng thu hoặc tổng chi trong ngày.
2. **Given** người dùng đang tạo hoặc sửa giao dịch **Chuyển khoản**, **When** người dùng chọn ví nguồn và ví đích trùng nhau (cùng là `"Ngân hàng"`), **Then** hệ thống chặn lưu và hiển thị thông báo lỗi rõ ràng rằng ví nguồn và ví đích phải khác nhau.
3. **Given** một giao dịch **Chuyển khoản** `1.000.000 ₫` từ `"Ngân hàng"` sang `"Tiền mặt"`, **When** người dùng xóa giao dịch này và xác nhận, **Then** `"Ngân hàng"` được hoàn lại `+1.000.000 ₫`, `"Tiền mặt"` giảm `-1.000.000 ₫` và tổng tài sản không đổi.

---

### User Story 3 - Danh sách nhóm theo ngày, chi tiết giao dịch & đính kèm ảnh (Priority: P2)

Tab **Giao dịch** hiển thị toàn bộ giao dịch được nhóm theo từng ngày (mới nhất trước), mỗi tiêu đề ngày có tổng **Thu** và tổng **Chi** trong ngày đó (không tính chuyển khoản). Danh sách sử dụng `TransactionTile` và cuộn mượt mà ngay cả khi có hàng nghìn giao dịch. Người dùng chạm vào một giao dịch để xem **Chi tiết giao dịch** (đầy đủ số tiền, loại, ví, danh mục, ngày giờ, ghi chú, ảnh hóa đơn nếu có) kèm nút **Sửa** và **Xóa** (có xác nhận). Khi tạo/sửa giao dịch, người dùng có thể đính kèm một ảnh hóa đơn tùy chọn; trên Web hoặc thiết bị không có camera thì có thể chọn ảnh từ máy mà không crash.

**Why this priority**: Giúp người dùng tra soát lịch sử chi tiêu nhanh chóng, dễ đọc theo ngày và lưu lại chứng từ hóa đơn thực tế.

**Independent Test**: Nạp nhiều giao dịch qua nhiều ngày (kể cả lúc sát nửa đêm), kiểm tra tổng thu/chi mỗi nhóm ngày, mở màn hình chi tiết xem đủ thông tin và thử đính kèm ảnh trên cả Web (không camera) lẫn Android.

**Acceptance Scenarios**:

1. **Given** ngày `23/12/2026` có 1 khoản thu `2.000.000 ₫`, 1 khoản chi `150.000 ₫` và 1 chuyển khoản `500.000 ₫`, **When** người dùng mở tab **Giao dịch**, **Then** nhóm ngày `23/12/2026` hiển thị tổng thu `+2.000.000 ₫` và tổng chi `-150.000 ₫` (không cộng khoản chuyển khoản `500.000 ₫`).
2. **Given** người dùng đang tạo giao dịch trên trình duyệt **Web** (không có camera trực tiếp), **When** người dùng bấm nút đính kèm ảnh hóa đơn, **Then** giao dịch gọi qua lớp `CameraService` dùng `image_picker` để chụp/chọn ảnh từ máy và xem trước; trên Web cho chọn ảnh từ máy; khi camera không khả dụng hoặc bị từ chối quyền thì hiển thị thông báo tiếng Việt thân thiện, không crash.
3. **Given** một giao dịch đã có ảnh đính kèm, **When** người dùng mở màn hình **Chi tiết giao dịch**, **Then** người dùng xem lại được ảnh đính kèm (có thể phóng to xem rõ hoặc xóa ảnh khi sửa giao dịch).

---

### User Story 4 - Tìm kiếm và lọc đa điều kiện (Priority: P2)

Người dùng có thể tìm kiếm giao dịch theo từ khóa trong **ghi chú** hoặc **tên danh mục** (không phân biệt chữ hoa/thường và **không phân biệt dấu tiếng Việt**). Đồng thời, người dùng có thể lọc kết hợp nhiều điều kiện: **khoảng ngày** (lối tắt `Hôm nay`, `7 ngày`, `Tháng này`, `Tháng trước`, `Tùy chọn`), **loại giao dịch** (Thu / Chi / Chuyển khoản), **một hoặc nhiều ví**, **một hoặc nhiều danh mục**, và **khoảng số tiền** (tối thiểu – tối đa). Giao diện hiển thị các bộ lọc đang áp dụng dưới dạng **chip** (có thể gỡ từng chip riêng lẻ), nút **Xóa tất cả**, và dòng tổng **Thu / Chi** của tập kết quả lọc.

**Why this priority**: Khi dữ liệu tăng lên hàng trăm đến hàng nghìn giao dịch, tìm kiếm tiếng Việt không dấu và lọc đa chiều là công cụ thiết yếu để kiểm soát dòng tiền.

**Independent Test**: Nạp bộ dữ liệu mẫu gồm thu, chi, chuyển khoản ở nhiều ví/danh mục/ngày khác nhau; tìm `"an uong"` phải khớp `"Ăn uống"`, tìm `"ca phe"` phải khớp ghi chú `"Cà phê sáng"`; kết hợp lọc khoảng ngày + loại + ví + danh mục + khoảng số tiền; gỡ từng chip và xóa tất cả; kiểm tra 2 trạng thái rỗng riêng biệt.

**Acceptance Scenarios**:

1. **Given** có giao dịch chi có ghi chú `"Cà phê sáng"` (danh mục `"Ăn uống"`), **When** người dùng tìm kiếm từ khóa `"ca phe"` hoặc `"CÀ PHÊ"` hoặc `"an uong"`, **Then** giao dịch đó đều xuất hiện trong kết quả tìm kiếm.
2. **Given** người dùng mở bảng bộ lọc, **When** người dùng chọn lối tắt `Tháng này`, loại `Chi`, ví `"MB Bank"`, danh mục `"Ăn uống"` và khoảng số tiền `50.000` – `500.000 ₫` rồi áp dụng, **Then** danh sách chỉ hiển thị các giao dịch thỏa mãn đồng thời tất cả điều kiện, hiển thị chip cho từng bộ lọc đang bật kèm tổng **Chi** của kết quả lọc.
3. **Given** người dùng đang áp dụng nhiều bộ lọc (như kịch bản trên), **When** người dùng bấm dấu `x` trên chip `"Ăn uống"`, **Then** chỉ điều kiện danh mục bị gỡ bỏ và danh sách/tổng thu chi tự cập nhật lại; khi bấm **Xóa tất cả**, toàn bộ bộ lọc và từ khóa bị xóa và danh sách quay về trạng thái đầy đủ.
4. **Given** ứng dụng hoàn toàn chưa có giao dịch nào, **When** người dùng mở tab **Giao dịch**, **Then** hệ thống hiển thị trạng thái rỗng **"Chưa có giao dịch"** kèm hướng dẫn và nút thêm giao dịch đầu tiên.
5. **Given** ứng dụng đã có giao dịch nhưng từ khóa/bộ lọc hiện tại không khớp bản ghi nào, **When** người dùng xem danh sách, **Then** hệ thống hiển thị trạng thái rỗng riêng **"Không có kết quả phù hợp"** kèm nút **Xóa bộ lọc**.

---

### User Story 5 - Trạng thái tải, lỗi, offline và đa nền tảng (Priority: P2)

Mọi màn hình trong tính năng (`Danh sách giao dịch`, `Thêm/Sửa giao dịch`, `Chi tiết giao dịch`, `Bộ lọc`) đều có đủ trạng thái đang tải, rỗng, lỗi thân thiện (kèm nút thử lại), chạy mượt trên cả **Android** và **Web**, hỗ trợ **Light/Dark mode** và layout responsive, đồng thời hoạt động đầy đủ khi **offline** và ở chế độ **Khách (Guest)**.

**Why this priority**: Đáp ứng chuẩn Zero-Crash và UI nhất quán của Hiến pháp Dự án trên cả hai nền tảng.

**Independent Test**: Mô phỏng loading/error ở tab Giao dịch và màn hình Chi tiết; kiểm tra hiển thị trên màn hình điện thoại (`< 600dp`) và Web rộng (`> 1024dp`), Light/Dark mode; tắt mạng và tải lại ứng dụng để xác nhận dữ liệu còn nguyên.

**Acceptance Scenarios**:

1. **Given** dữ liệu giao dịch đang được truy vấn, **When** chưa có kết quả, **Then** hiển thị trạng thái đang tải chuẩn (`AppLoading` / skeleton), không để màn hình trắng.
2. **Given** xảy ra lỗi đọc hoặc ghi dữ liệu, **When** lỗi phát sinh, **Then** hiển thị thông báo tiếng Việt thân thiện (không lộ raw exception) kèm nút **Thử lại**.
3. **Given** người dùng đang offline và chưa đăng nhập (Guest), **When** thêm/sửa/xóa giao dịch và tìm kiếm/lọc, **Then** mọi thao tác hoàn thành ngay trên thiết bị và giữ nguyên sau khi tải lại.

---

### Edge Cases

- **Số tiền rất lớn (hàng tỷ VND)**: Nhập và hiển thị số tiền như `12.500.000.000 ₫` (tối đa `999.999.999.999 ₫`) phải dùng số nguyên VND, chữ số thẳng hàng (`tabular figures`), không sai số và không tràn/cắt cụt gây hiểu nhầm giá trị trong `TransactionTile`.
- **Ghi chú rất dài**: Giới hạn tối đa `200` ký tự; khi hiển thị trong danh sách thì cắt gọn `ellipsis` 1 dòng, trong màn hình Chi tiết giao dịch thì hiển thị đầy đủ nhiều dòng.
- **Đổi ví hoặc đổi danh mục của giao dịch đã có**: Khi người dùng sửa giao dịch và chuyển sang ví khác, số dư ví cũ phải tự động hoàn lại và số dư ví mới thay đổi tương ứng. Khi sửa giao dịch đã lưu, hệ thống **khóa cố định loại giao dịch** (`Chi` / `Thu` / `Chuyển khoản`) — chỉ cho sửa số tiền, ví, danh mục cùng loại, ngày giờ, ghi chú và ảnh; muốn đổi loại thì xóa và tạo lại.
- **Giao dịch lúc nửa đêm và múi giờ**: Giao dịch lưu theo thời điểm chính xác (`DateTime`); việc nhóm theo ngày và lọc theo lối tắt `Hôm nay`, `7 ngày`, `Tháng này`, `Tháng trước` luôn tính theo **múi giờ cục bộ của thiết bị** từ `00:00:00.000` đến `23:59:59.999` để tránh giao dịch lúc `00:05` hoặc `23:55` bị nhảy nhầm ngày.
- **Danh sách rất dài (hàng nghìn giao dịch)**: Cần tải phân trang (hoặc lazy loading theo đợt) để mở màn hình nhanh và cuộn mượt, đồng thời tổng thu/chi của kết quả lọc vẫn tính chính xác trên toàn bộ tập khớp bộ lọc (không chỉ trên trang đang hiển thị).
- **Lọc theo ví hoặc danh mục đã lưu trữ**: Trong bảng bộ lọc, người dùng vẫn có thể xem/chọn các ví hoặc danh mục đã lưu trữ (có nhãn `(Đã lưu trữ)`) để tra soát lại giao dịch lịch sử của chúng.
- **Khoảng số tiền lọc ngược nhau (`min > max`) hoặc ngày lọc ngược (`from > to`)**: Báo lỗi xác thực rõ ràng trên bảng bộ lọc thay vì âm thầm trả danh sách rỗng gây hiểu nhầm.
- **Chuyển khoản trong bộ lọc ví & danh mục**: Khi lọc theo một ví `A`, mọi giao dịch chuyển khoản có `A` là ví nguồn **hoặc** ví đích đều được hiển thị. Khi lọc theo một hoặc nhiều danh mục, giao dịch chuyển khoản (vốn không có danh mục) mặc định bị loại trừ khỏi kết quả lọc.
- **Tạo giao dịch mới khi ví mặc định gần nhất đã bị lưu trữ hoặc chưa có ví nào**: Nếu ví dùng gần nhất đã bị lưu trữ/xóa, tự chọn ví đang hoạt động đầu tiên; nếu người dùng **chưa có ví đang hoạt động nào**, hiển thị hướng dẫn và nút chuyển nhanh sang màn hình **Tạo ví** (`/wallets/new`).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Hệ thống PHẢI cho phép người dùng thêm, sửa và xóa mềm giao dịch **Chi** (`expense`) và **Thu** (`income`) với các thông tin: số tiền (số nguyên VND, `> 0`, tối đa `999.999.999.999`), ví, danh mục (đúng loại thu/chi), ngày giờ phát sinh (lưu UTC, hiển thị theo múi giờ thiết bị, mặc định thời điểm hiện tại, cho phép chọn ngày quá khứ, **không cho chọn ngày tương lai quá hôm nay**), ghi chú tùy chọn (tối đa `200` ký tự) và ảnh đính kèm tùy chọn.
- **FR-002**: Hệ thống PHẢI từ chối lưu khi số tiền bằng `0`, là số âm, hoặc để trống; và hiển thị thông báo lỗi tiếng Việt rõ ràng.
- **FR-003**: Màn hình nhập giao dịch PHẢI cung cấp ô nhập số tiền chuẩn (`AppAmountField` hoặc bàn phím số tích hợp) kèm các nút gợi ý cộng nhanh mức tiền thường dùng (ví dụ `+10.000`, `+50.000`, `+100.000`, `+500.000`).
- **FR-004**: Khi tạo giao dịch mới, hệ thống PHẢI tự động chọn sẵn ví và danh mục từ giao dịch gần nhất cùng loại (nếu vẫn đang hoạt động); nếu chưa có giao dịch cùng loại (hoặc mục cũ đã lưu trữ/xóa), mặc định chọn **ví đang hoạt động đầu tiên** và danh mục **`"Khác"`** cùng loại. **KHÔNG ĐƯỢC** hiển thị ví hoặc danh mục đã lưu trữ trong danh sách lựa chọn tạo mới. Đối với giao dịch cũ thuộc ví/danh mục đã lưu trữ, hệ thống PHẢI hiển thị đúng thông tin khi xem danh sách, chi tiết và khi mở sửa.
- **FR-005**: Hệ thống PHẢI cho phép người dùng tạo, sửa và xóa mềm giao dịch **Chuyển khoản nội bộ** (`transfer`) giữa hai ví **khác nhau** và đều chưa lưu trữ (chặn chọn cùng 1 ví), không gắn danh mục (`categoryId = null`), không tính vào tổng thu hoặc tổng chi của nhóm ngày hay kết quả lọc, đảm bảo tổng tài sản không đổi, và **cho phép ví nguồn xuống số dư âm** (chỉ cảnh báo màu `danger`, không chặn).
- **FR-006**: Mọi thao tác thêm, sửa (kể cả đổi số tiền hoặc đổi ví), và xóa mềm giao dịch PHẢI làm số dư ví và tổng tài sản (từ module `010`) tự động cập nhật chính xác theo thời gian thực.
- **FR-007**: Khi người dùng sửa một giao dịch đã tồn tại, hệ thống PHẢI **khóa cố định loại giao dịch** (`Chi` / `Thu` / `Chuyển khoản`), chỉ cho phép sửa số tiền, ví, danh mục cùng loại, ngày giờ, ghi chú và ảnh (muốn đổi loại thì xóa và tạo lại). Nếu ví hoặc danh mục của giao dịch cũ đã bị lưu trữ, vẫn hiển thị đúng và giữ nguyên được khi sửa các trường khác.
- **FR-008**: Hệ thống PHẢI cho phép gắn ghi chú văn bản cho mọi giao dịch và hỗ trợ tối đa **1 ảnh hóa đơn/chứng từ** tùy chọn (nén xuống khoảng `1280px` cạnh dài trước khi lưu, lưu tệp ảnh cục bộ và chỉ lưu đường dẫn trong cột `attachment_path`, xem lại được trong **Chi tiết giao dịch**). Trên Web hoặc thiết bị không có camera, hệ thống PHẢI cho chọn ảnh từ máy thông qua lớp `CameraService` và không được crash; việc có thêm package chọn/nén ảnh hay không được quyết định ở `/speckit-plan` (mục "Đề xuất cần Team Lead duyệt").
- **FR-009**: Tab **Giao dịch** PHẢI hiển thị danh sách giao dịch được nhóm theo ngày (mới nhất trước), mỗi nhóm ngày hiển thị tổng **Thu** và tổng **Chi** (không tính chuyển khoản), sử dụng `TransactionTile`, tải theo trang **`30` mục/lần** (cuộn vô hạn mượt khi có hàng nghìn bản ghi).
- **FR-010**: Hệ thống PHẢI có màn hình **Chi tiết giao dịch** hiển thị đầy đủ thông tin (số tiền, loại, ví nguồn/đích, danh mục, ngày giờ, ghi chú, nguồn nhập, ảnh đính kèm nếu có) cùng nút **Sửa** và nút **Xóa** (có hộp thoại xác nhận `AppDialog`).
- **FR-011**: Hệ thống PHẢI hỗ trợ tìm kiếm từ khóa trong **ghi chú** và **tên danh mục**, không phân biệt chữ hoa/thường và **không phân biệt dấu tiếng Việt** (kể cả ký tự `đ`/`Đ`), áp dụng debounce khoảng **`300ms`** và kết hợp theo phép `AND` với các bộ lọc khác.
- **FR-012**: Hệ thống PHẢI hỗ trợ lọc kết hợp đồng thời các điều kiện: **khoảng ngày** (`Hôm nay`, `7 ngày`, `Tháng này`, `Tháng trước`, `Tùy chọn`), **loại giao dịch** (`Thu` / `Chi` / `Chuyển khoản`), **một hoặc nhiều ví** (kể cả ví đã lưu trữ; với chuyển khoản tính cả ví nguồn lẫn ví đích), **một hoặc nhiều danh mục** (kể cả danh mục đã lưu trữ; khi đang lọc theo danh mục thì mặc định loại trừ chuyển khoản), và **khoảng số tiền** (`min` – `max`). Hệ thống PHẢI chặn khoảng ngày ngược (`from > to`) hoặc khoảng tiền ngược (`min > max`).
- **FR-013**: Khi đang có bộ lọc hoặc từ khóa tìm kiếm, hệ thống PHẢI hiển thị các **chip bộ lọc** có thể gỡ bỏ từng cái, nút **Xóa tất cả**, và **tổng Thu / tổng Chi / số lượng giao dịch** tính trên toàn bộ kết quả khớp bộ lọc. Bộ lọc **không** lưu giữa các lần mở ứng dụng.
- **FR-014**: Hệ thống PHẢI phân biệt rõ hai trạng thái rỗng: **"Chưa có giao dịch"** (kèm nút tạo giao dịch đầu tiên) và **"Không có kết quả phù hợp"** (kèm nút xóa bộ lọc).
- **FR-015**: Mọi màn hình trong tính năng PHẢI có đủ 3 trạng thái **đang tải (loading)**, **rỗng (empty)** và **lỗi (error thân thiện kèm nút Thử lại)** bằng các Shared Widgets chuẩn theo `design-system/spendwise/MASTER.md`.
- **FR-016**: Toàn bộ tính năng PHẢI hoạt động đầy đủ **offline**, ở chế độ **Khách (Guest)**, trên cả **Android** và **Web**, hỗ trợ **Light/Dark mode** và layout responsive (`< 600dp`, `600–1024dp`, `> 1024dp`).

### Key Entities *(include if feature involves data)*

- **Giao dịch (`Transaction`)**: Đại diện cho một khoản thu, chi hoặc chuyển khoản nội bộ. Thuộc tính chính: mã định danh duy nhất (UUID v4), chủ sở hữu (nullable khi Guest), loại (`income` / `expense` / `transfer`), số tiền (số nguyên VND `> 0`), ví nguồn (`wallet_id`), ví đích (`to_wallet_id` — chỉ cho `transfer`), danh mục (`category_id` — bắt buộc cho `income`/`expense`, rỗng cho `transfer`), ghi chú, thời điểm phát sinh (`occurred_at`), đường dẫn ảnh đính kèm (`attachment_path`), nguồn nhập (`source`, mặc định `manual`), dấu thời gian tạo/cập nhật/xóa mềm và trạng thái đồng bộ.
- **Bộ lọc giao dịch (`TransactionFilter`)**: Trạng thái lọc tại giao diện gồm: từ khóa tìm kiếm, khoảng ngày (và preset), tập loại giao dịch, danh sách ID ví, danh sách ID danh mục, số tiền tối thiểu và tối đa.
- **Nhóm giao dịch theo ngày (`TransactionDayGroup`)**: Kết quả nhóm từ danh sách giao dịch theo ngày địa phương (`yyyy-MM-dd`), chứa danh sách giao dịch trong ngày, tổng `income` và tổng `expense` của ngày đó.
- **Tùy chọn nhập nhanh gần đây**: Lưu cục bộ (`app_settings`) ID ví và danh mục dùng gần nhất theo từng loại giao dịch để tự động chọn sẵn khi mở form tạo mới.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Người dùng có thể ghi xong một giao dịch chi tiêu thông thường (với ví và danh mục mặc định dùng gần nhất) trong dưới `10` giây trên cả mobile và Web.
- **SC-002**: `100%` thao tác thêm, sửa, xóa mềm giao dịch thu/chi/chuyển khoản cập nhật chính xác số dư ví và tổng tài sản khớp tuyệt đối với công thức tính tay (kể cả số tiền hàng chục tỷ VND).
- **SC-003**: `100%` tìm kiếm tiếng Việt không dấu (ví dụ `"ca phe"`, `"an uong"`, `"dien thoai"`, `"dong tien nha"`) trả về đúng các giao dịch khớp trong ghi chú hoặc tên danh mục.
- **SC-004**: Với bộ dữ liệu `2.000` giao dịch cục bộ, danh sách tab **Giao dịch** mở và cuộn mượt, không giật khung hình hoặc đơ trình duyệt; kết quả tìm kiếm/lọc hiển thị trong dưới `1` giây.
- **SC-005**: `100%` thao tác đính kèm ảnh trên Web (hoặc thiết bị không có camera) không phát sinh crash hay màn hình lỗi kỹ thuật.
- **SC-006**: `100%` màn hình trong phạm vi tính năng hiển thị chuẩn trên Light mode, Dark mode, khung hình điện thoại (`< 600dp`) và Web rộng (`> 1024dp`).

## Out of Scope

- Nhập giao dịch bằng **OCR quét hóa đơn** (thuộc `specs/002`).
- Nhập giao dịch bằng **ngôn ngữ tự nhiên (NLP)** hoặc **giọng nói** (thuộc `specs/003`).
- **Giao dịch định kỳ**, nhắc nhở ghi chép, khóa PIN / sinh trắc học (thuộc `specs/012`).
- **Biểu đồ thống kê & Dashboard** tổng quan (thuộc `specs/020`).
- **Ngân sách** theo danh mục và **mục tiêu tiết kiệm** (thuộc `specs/021`).
- **Chia tiền nhóm** và **xuất file báo cáo** (thuộc `specs/022`).
- **Đồng bộ đám mây (Cloud sync)** và tải ảnh lên Supabase Storage (thuộc `specs/001`).

## Assumptions

- Tính năng tái sử dụng hoàn toàn hệ thống giao diện (`Theme`, `MASTER.md`, Shared Widgets), bảng Drift `transactions` (theo `docs/db-schema.md`), `CameraService` fallback (`lib/core/platform/camera_service.dart`), và các public provider của module `010` (`walletsProvider`, `allWalletsMapProvider`, `categoriesProvider`, `expenseCategoriesProvider`, `incomeCategoriesProvider`, `allCategoriesMapProvider`).
- Nhánh `feat/hieu-wallets-categories` (`010`) sẽ được merge vào `dev` và rebase/merge vào nhánh `011` trước khi bắt đầu bước `/speckit-implement`.
- Khi ghi giao dịch từ màn hình thủ công này, cột `source` luôn lưu giá trị `'manual'`.
- Ngày giờ lọc theo múi giờ cục bộ của thiết bị; khoảng ngày mặc định khi mở tab Giao dịch là **tất cả giao dịch** (hoặc có thể chọn nhanh `Tháng này`).
- Các nút gợi ý nhanh mức tiền mặc định: `+10.000`, `+50.000`, `+100.000`, `+500.000` (cộng dồn vào số tiền đang nhập).
- Khi danh mục/ví dùng gần nhất bị lưu trữ hoặc xóa, form tạo mới tự động rơi về ví đang hoạt động đầu tiên và danh mục `"Khác"` cùng loại.
- Không thêm package mới khi chưa được Team Lead phê duyệt (theo Nguyên tắc III Hiến pháp).

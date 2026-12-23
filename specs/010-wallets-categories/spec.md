# Feature Specification: Quản lý Đa ví và Danh mục Thu/Chi

**Feature Branch**: `feat/hieu-wallets-categories`

**Created**: 2026-12-23

**Status**: Draft

**Input**: User description: "Tạo spec cho tính năng 'Quản lý Đa ví và Danh mục Thu/Chi' của app SpendWise (specs/010-wallets-categories, dải số của Hiếu). Yêu cầu: Đa ví (danh sách ví, số dư hiện tại, tổng tài sản, tạo/sửa/lưu trữ/xóa mềm, loại Tiền mặt/Ngân hàng/Ví điện tử, kéo thả sắp xếp, không cho xóa hẳn ví đã có giao dịch chỉ cho lưu trữ có thông báo rõ lý do); Danh mục Thu/Chi (2 tab Chi và Thu, danh mục mặc định không cho xóa chỉ cho ẩn, tạo/sửa/lưu trữ danh mục tùy chỉnh với tên/icon/màu từ bộ chuẩn, không cho trùng tên trong cùng loại); loading/empty/error state; chạy tốt offline và trên Web; Guest dùng được."

## Clarifications

### Session 2026-12-23

- Q: Quy tắc cho danh mục mặc định `"Khác"`, đổi loại danh mục mặc định và xóa danh mục tùy chỉnh đã có giao dịch? → A: Có sẵn 1 danh mục `"Khác"` cho mỗi loại (Chi và Thu) không thể ẩn/xóa; danh mục mặc định không được đổi loại thu/chi; danh mục tùy chỉnh đã có giao dịch chỉ được lưu trữ (không xóa hẳn), chưa có giao dịch thì được xóa mềm.
- Q: Có cho phép đổi loại ví sau khi ví đã có giao dịch liên kết không? → A: Không cho đổi loại ví sau khi ví đã có ít nhất 1 giao dịch liên kết (khóa ô chọn loại ví và hiển thị giải thích rõ lý do).
- Q: Áp dụng giới hạn số lượng ví chưa lưu trữ và độ dài tên ví/danh mục như thế nào? → A: Tối đa `20` ví chưa lưu trữ; tên ví `1–30` ký tự; tên danh mục `1–24` ký tự.
- Q: Khi số dư hiện tại của ví bị âm thì xử lý thế nào và có cho sửa tay số dư hiện tại không? → A: Cho phép số dư hiện tại âm (chỉ hiển thị dấu `-` và màu cảnh báo `danger`, không chặn giao dịch); không cho sửa tay trực tiếp số dư hiện tại (chỉ tính động từ số dư ban đầu và giao dịch).
- Q: Khi kiểm tra trùng tên ví/danh mục có tính cả mục đã lưu trữ không? → A: Chỉ kiểm tra trùng tên trong các mục đang hoạt động (chưa lưu trữ, chưa xóa mềm); khi khôi phục một mục đã lưu trữ mà trùng tên với mục đang hoạt động thì chặn và hướng dẫn đổi tên trước khi khôi phục.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Quản lý danh sách ví và theo dõi tổng tài sản (Priority: P1)

Người dùng mở khu vực Quản lý Ví để xem tất cả nguồn tiền của mình (Tiền mặt, Ngân hàng, Ví điện tử), số dư hiện tại của từng ví và tổng tài sản ròng. Người dùng có thể tạo ví mới (bao gồm ví đầu tiên khi danh sách đang rỗng), chỉnh sửa thông tin ví (tên, loại ví, số dư ban đầu, màu sắc, biểu tượng) và thấy số dư tự động phản ánh chính xác khi có giao dịch thu, chi hoặc chuyển khoản.

**Why this priority**: Ví tiền là nền tảng bắt buộc trước khi người dùng có thể ghi chép giao dịch, theo dõi số dư hay lập báo cáo. Hoàn thành riêng luồng này đã mang lại giá trị MVP rõ ràng ngay cả khi chưa có giao dịch.

**Independent Test**: Mở màn hình Ví trên dữ liệu trống (hoặc ở chế độ Khách/Guest, không cần mạng), tạo ví đầu tiên, sửa số dư ban đầu, kiểm tra hiển thị tổng tài sản và kiểm chứng số dư tự tính lại khi có bản ghi giao dịch thu/chi/chuyển khoản liên quan.

**Acceptance Scenarios**:

1. **Given** người dùng chưa có ví nào (danh sách rỗng), **When** người dùng mở màn hình Quản lý Ví, **Then** hệ thống hiển thị trạng thái rỗng kèm lời hướng dẫn rõ ràng và nút hành động tạo ví đầu tiên.
2. **Given** người dùng đang ở trạng thái rỗng hoặc màn hình danh sách ví, **When** người dùng chọn tạo ví mới, nhập tên `"Ví tiền mặt"`, chọn loại `Tiền mặt`, nhập số dư ban đầu `1.000.000 ₫`, chọn màu và biểu tượng hợp lệ rồi lưu, **Then** ví mới xuất hiện trong danh sách với số dư hiện tại là `1.000.000 ₫` và tổng tài sản tăng lên đúng `1.000.000 ₫`.
3. **Given** ví `"Ngân hàng"` đã có số dư ban đầu `5.000.000 ₫` và có một giao dịch chi `200.000 ₫` (số dư hiện tại `4.800.000 ₫`), **When** người dùng sửa số dư ban đầu thành `6.000.000 ₫` rồi lưu, **Then** số dư hiện tại của ví tự động cập nhật thành `5.800.000 ₫` và tổng tài sản tăng thêm `1.000.000 ₫`.
4. **Given** người dùng mở biểu mẫu tạo hoặc sửa ví, **When** người dùng nhập số dư ban đầu là số âm (ví dụ `-500.000`), **Then** hệ thống từ chối lưu và hiển thị thông báo lỗi rõ ràng rằng số dư ban đầu không được âm.
5. **Given** người dùng mở biểu mẫu tạo ví mới, **When** người dùng để trống ô số dư ban đầu và nhấn lưu (với các trường bắt buộc khác hợp lệ), **Then** hệ thống mặc định lưu số dư ban đầu là `0 ₫`.
6. **Given** người dùng đã có ví đang hoạt động tên `"MB Bank"`, **When** người dùng tạo hoặc sửa một ví đang hoạt động khác thành `"mb bank"` (hoặc `"  MB Bank  "`), **Then** hệ thống từ chối lưu và hiển thị thông báo lỗi rõ ràng rằng tên ví đã tồn tại.
7. **Given** ví `"Tiền mặt"` và ví `"Ngân hàng"` đều đang hoạt động, **When** có phát sinh giao dịch thu, chi hoặc chuyển khoản từ `"Ngân hàng"` sang `"Tiền mặt"`, **Then** số dư từng ví tự động cập nhật theo đúng công thức: số dư ban đầu cộng thu, trừ chi, trừ chuyển đi, cộng chuyển đến; giao dịch chuyển khoản không làm thay đổi tổng tài sản.
8. **Given** người dùng đang ở trạng thái chưa đăng nhập (Guest) và thiết bị ngoại tuyến (offline), **When** người dùng tạo hoặc chỉnh sửa ví, **Then** dữ liệu được lưu thành công ngay tại thiết bị và giữ nguyên sau khi tải lại ứng dụng/trình duyệt.

---

### User Story 2 - Quản lý danh mục Thu/Chi (Priority: P1)

Người dùng truy cập khu vực Danh mục Thu/Chi được tách thành hai tab riêng biệt (**Chi** và **Thu**). Ngay lần đầu sử dụng đã có sẵn bộ danh mục mặc định. Người dùng có thể tạo danh mục tùy chỉnh (tên, biểu tượng, màu từ bộ chuẩn của ứng dụng), chỉnh sửa, lưu trữ/ẩn danh mục tùy chỉnh và ẩn/hiện lại danh mục mặc định (nhưng không được xóa danh mục mặc định).

**Why this priority**: Danh mục là dữ liệu gốc song hành cùng ví để phân loại dòng tiền, phục vụ trực tiếp cho ghi chép giao dịch, thống kê và ngân sách.

**Independent Test**: Mở màn hình Danh mục, chuyển qua lại giữa tab **Chi** và tab **Thu**, thử ẩn danh mục mặc định, tạo danh mục tùy chỉnh mới, thử tạo danh mục trùng tên trong cùng loại và kiểm tra phản hồi.

**Acceptance Scenarios**:

1. **Given** người dùng lần đầu mở màn hình Danh mục (chưa từng tạo danh mục nào), **When** màn hình tải xong, **Then** hệ thống hiển thị đầy đủ bộ danh mục mặc định tách đúng theo tab **Chi** và tab **Thu**, mỗi danh mục có biểu tượng và màu chuẩn dễ phân biệt.
2. **Given** người dùng đang ở tab **Chi** và đã có danh mục `"Ăn uống"`, **When** người dùng tạo danh mục mới trong tab **Chi** với tên `"Ăn uống"` (kể cả khác chữ hoa/thường hoặc dư khoảng trắng đầu/cuối như `"  ăn uống  "`), **Then** hệ thống từ chối lưu và hiển thị thông báo lỗi rõ ràng rằng tên danh mục đã tồn tại trong cùng loại.
3. **Given** người dùng đang ở tab **Chi** đã có danh mục `"Quà tặng"`, **When** người dùng tạo danh mục mới `"Quà tặng"` trong tab **Thu**, **Then** hệ thống cho phép lưu bình thường vì quy tắc không trùng tên chỉ áp dụng trong cùng một loại (Chi hoặc Thu).
4. **Given** danh mục `"Ăn uống"` là danh mục mặc định (không phải `"Khác"`), **When** người dùng mở tùy chọn thao tác của danh mục này, **Then** hành động xóa và đổi loại thu/chi không khả dụng (hoặc bị chặn kèm lý do rõ ràng), nhưng người dùng có thể chọn **Ẩn (lưu trữ)**; sau khi ẩn, danh mục không còn hiển thị trong danh sách đang hoạt động.
5. **Given** danh mục `"Khác"` là danh mục mặc định của tab **Chi** hoặc tab **Thu**, **When** người dùng mở tùy chọn thao tác của danh mục này, **Then** hệ thống không cho phép xóa, ẩn hoặc đổi loại danh mục `"Khác"` và giải thích rõ lý do (mỗi loại luôn cần danh mục `"Khác"` mặc định).
6. **Given** người dùng đã tự tạo một danh mục tùy chỉnh (ví dụ `"Cà phê"` trong tab **Chi**), **When** người dùng chọn sửa tên/biểu tượng/màu sắc rồi lưu, **Then** danh mục hiển thị thông tin cập nhật mới trong danh sách.
7. **Given** danh mục tùy chỉnh `"Cà phê"` đã có giao dịch liên kết, **When** người dùng cố xóa danh mục này, **Then** hệ thống chặn xóa và hướng dẫn chọn **Lưu trữ (ẩn)** để bảo toàn lịch sử; nếu chưa có giao dịch nào, hệ thống cho phép xóa mềm sau khi xác nhận.
8. **Given** người dùng chưa có danh mục tùy chỉnh nào và đã ẩn toàn bộ các danh mục mặc định có thể ẩn (chỉ còn `"Khác"`), hoặc bộ lọc danh mục **Đã lưu trữ** chưa có mục nào, **When** người dùng mở chế độ xem đó, **Then** hệ thống hiển thị hướng dẫn và nút tạo mới / quay lại rõ ràng.

---

### User Story 3 - Lưu trữ, xóa mềm ví và sắp xếp thứ tự ví (Priority: P2)

Người dùng có thể sắp xếp lại thứ tự hiển thị của các ví bằng thao tác kéo thả để đưa ví hay dùng lên đầu. Khi không còn sử dụng một ví, người dùng có thể **lưu trữ (archive)** ví đó hoặc **xóa mềm** nếu ví chưa có bất kỳ giao dịch nào; nếu ví đã có giao dịch, hệ thống chặn xóa và hướng dẫn người dùng chọn lưu trữ để bảo toàn lịch sử tài chính.

**Why this priority**: Giúp danh sách ví gọn gàng và an toàn dữ liệu khi người dùng sử dụng lâu dài với nhiều nguồn tiền.

**Independent Test**: Tạo 3 ví, kéo thả đổi thứ tự rồi tải lại ứng dụng để xác nhận thứ tự được giữ nguyên; lưu trữ 1 ví và kiểm chứng hành vi hiển thị/tổng tài sản; thử xóa ví đã có giao dịch (phải bị chặn kèm lý do) và xóa mềm ví chưa có giao dịch.

**Acceptance Scenarios**:

1. **Given** ví `"MoMo"` đang hoạt động với số dư `500.000 ₫`, **When** người dùng chọn **Lưu trữ** và xác nhận, **Then** ví được chuyển sang trạng thái đã lưu trữ (ẩn khỏi danh sách ví đang hoạt động), số dư `500.000 ₫` không còn được cộng vào **Tổng tài sản**, và người dùng có thể xem lại ví này trong mục/bộ lọc **Đã lưu trữ** để **Khôi phục** khi cần.
2. **Given** ví `"MoMo"` hoặc danh mục `"Ăn uống"` đang ở trạng thái **Đã lưu trữ**, **When** người dùng mở mục/bộ lọc **Đã lưu trữ** và chọn **Khôi phục**, **Then** mục đó quay trở lại danh sách đang hoạt động (nếu khôi phục ví thì số dư được cộng lại vào **Tổng tài sản**).
3. **Given** ví `"Ngân hàng"` đã có ít nhất 1 giao dịch liên quan (là ví nguồn hoặc ví đích chuyển khoản), **When** người dùng chọn thao tác **Xóa ví**, **Then** hệ thống không cho phép xóa, giữ nguyên dữ liệu ví và hiển thị thông báo rõ lý do (ví đã có giao dịch, vui lòng chọn Lưu trữ để giữ nguyên lịch sử) kèm tùy chọn chuyển sang Lưu trữ.
4. **Given** ví `"Ví phụ"` không tồn tại bất kỳ bản ghi giao dịch nào tham chiếu tới ví (kể cả đã xóa mềm), **When** người dùng chọn **Xóa ví** và xác nhận trên hộp thoại cảnh báo, **Then** ví bị xóa mềm khỏi danh sách đang hoạt động và có thông báo xác nhận thành công.
5. **Given** người dùng có ít nhất 2 ví đang hoạt động (`A`, `B`, `C`), **When** người dùng kéo thả ví `C` lên vị trí đầu tiên trên Android hoặc Web, **Then** thứ tự hiển thị đổi ngay thành `C`, `A`, `B` và thứ tự này được lưu bền vững sau khi đóng/mở lại ứng dụng.

---

### User Story 4 - Xử lý trạng thái tải, rỗng, lỗi và sử dụng đa nền tảng (Priority: P2)

Trên cả Android và Web (cả Light mode lẫn Dark mode, màn hình hẹp lẫn màn hình rộng), mọi màn hình quản lý ví và danh mục đều có trạng thái đang tải, trạng thái rỗng kèm nút tạo mới, và thông báo lỗi thân thiện khi thao tác lưu/đọc dữ liệu gặp sự cố.

**Why this priority**: Đảm bảo trải nghiệm ổn định, không màn hình trắng, không văng lỗi khi người dùng thao tác trên Web hoặc thiết bị yếu/lỗi dữ liệu cục bộ.

**Independent Test**: Kiểm tra cả hai màn hình trên kích thước điện thoại và trình duyệt desktop, ở cả chế độ Sáng và Tối, mô phỏng đang tải/danh sách rỗng/lỗi đọc dữ liệu để xác nhận hiển thị đúng thành phần chuẩn và có nút thử lại.

**Acceptance Scenarios**:

1. **Given** hệ thống đang nạp danh sách ví hoặc danh mục, **When** dữ liệu chưa sẵn sàng, **Then** người dùng nhìn thấy trạng thái đang tải rõ ràng (không để màn hình trắng).
2. **Given** quá trình đọc hoặc ghi dữ liệu gặp sự cố, **When** lỗi xảy ra, **Then** hệ thống hiển thị thông báo tiếng Việt thân thiện (không lộ lỗi kỹ thuật thô) kèm nút **Thử lại**.
3. **Given** người dùng mở màn hình trên trình duyệt Web màn hình rộng, **When** thao tác tạo/sửa/kéo thả sắp xếp ví và chuyển tab danh mục, **Then** giao diện tự co giãn gọn gàng theo chuẩn bố cục của ứng dụng, không tràn chữ hay mất khả năng kéo thả bằng chuột.

---

### Edge Cases

- **Tên ví hoặc tên danh mục quá dài**: Khi người dùng nhập vượt quá giới hạn ký tự cho phép (**tối đa `30` ký tự cho tên ví** và **tối đa `24` ký tự cho tên danh mục**) hoặc để trống/chỉ nhập khoảng trắng, biểu mẫu phải báo lỗi rõ ràng; khi hiển thị tên dài trong giới hạn, văn bản được cắt gọn thẩm mỹ (`...`) mà không làm vỡ bố cục hay đẩy lệch số dư.
- **Đạt giới hạn `20` ví chưa lưu trữ**: Khi người dùng đã có đủ `20` ví đang hoạt động, nút tạo ví mới hoặc thao tác khôi phục ví từ mục **Đã lưu trữ** phải bị chặn và hiển thị thông báo rõ lý do (vui lòng lưu trữ hoặc xóa ví không dùng trước khi thêm/khôi phục).
- **Số dư hiện tại âm**: Khi tổng chi/chuyển đi vượt quá số dư ban đầu cộng thu/chuyển đến, số dư hiện tại được phép mang giá trị âm, hiển thị dấu `-` sát trước số và tô màu `danger` theo `MASTER.md` mục 3.3 (không chặn giao dịch). Người dùng không thể sửa tay số dư hiện tại.
- **Số dư rất lớn (hàng tỷ đến hàng nghìn tỷ VND)**: Nhập và hiển thị số dư hàng tỷ (ví dụ `12.500.000.000 ₫`) phải định dạng đúng dấu chấm phân tách hàng nghìn, dùng chữ số thẳng hàng, không bị tràn khung, không xuống dòng làm hiểu nhầm giá trị và không sai số do số thực.
- **Tạo nhiều ví cùng tên**: Hệ thống từ chối nếu tên ví (sau khi cắt khoảng trắng đầu/cuối và không phân biệt chữ hoa/thường) trùng với một ví đang hoạt động khác theo `FR-009`. Nếu tên trùng với một ví đang ở trạng thái **Đã lưu trữ**, người dùng vẫn được tạo ví mới; nếu sau đó người dùng cố khôi phục ví cũ trùng tên với ví đang hoạt động, hệ thống chặn khôi phục và hướng dẫn đổi tên trước.
- **Đổi loại ví khi đã có giao dịch**: Khi ví đã phát sinh ít nhất 1 giao dịch (ví nguồn hoặc ví đích chuyển khoản), ô chọn loại ví bị khóa và không thể thay đổi; giao diện hiển thị ghi chú rõ lý do để tránh làm sai lệch phân loại nguồn tiền lịch sử. Nếu ví chưa có giao dịch nào, người dùng vẫn đổi loại ví bình thường.
- **Xóa ví đã có giao dịch từng bị xóa mềm**: Nếu một ví chỉ còn giao dịch đã bị xóa mềm (không còn giao dịch đang hoạt động), hệ thống vẫn cần kiểm tra lịch sử để bảo đảm toàn vẹn tham chiếu dữ liệu khi đồng bộ sau này (ưu tiên chặn xóa cứng/bảo vệ liên kết và hướng dẫn lưu trữ).
- **Lưu trữ ví cuối cùng đang hoạt động**: Khi người dùng lưu trữ ví duy nhất còn lại, màn hình danh sách ví đang hoạt động chuyển về trạng thái rỗng kèm nút tạo ví mới mà không gây lỗi.
- **Mở trên Web khi kéo thả**: Thao tác kéo thả sắp xếp ví phải dùng được bằng cả cảm ứng (Android) lẫn chuột (Web), kèm nút điều khiển hỗ trợ bàn phím/con trỏ nếu cần để đảm bảo khả năng tiếp cận.
- **Lưu trữ danh mục tùy chỉnh đang có giao dịch cũ**: Khi ẩn/lưu trữ danh mục đã được dùng trong các giao dịch trước đó, các giao dịch lịch sử vẫn giữ nguyên tên, biểu tượng và màu của danh mục đó, chỉ ẩn khỏi danh sách lựa chọn đang hoạt động.
- **Cắt tỉa khoảng trắng & không phân biệt hoa/thường khi kiểm tra trùng tên danh mục**: Ví dụ `"ăn uống"`, `"ĂN UỐNG"` và `" Ăn uống "` trong cùng loại **Chi** đều bị xem là trùng tên.
- **Số tiền nhập có ký tự không phải số**: Ô nhập số dư ban đầu tự lọc bỏ ký tự không hợp lệ (chữ cái, ký hiệu lạ), giữ định dạng tiền tệ dễ đọc.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Hệ thống PHẢI hiển thị danh sách các ví đang hoạt động kèm loại ví (`Tiền mặt`, `Ngân hàng`, `Ví điện tử`), biểu tượng, màu nhận diện, số dư hiện tại của từng ví và tổng tài sản trên đầu màn hình.
- **FR-002**: Hệ thống PHẢI cho phép người dùng tạo ví mới với các trường: tên ví (bắt buộc, `1–30` ký tự sau khi cắt khoảng trắng đầu/cuối), loại ví (`Tiền mặt` / `Ngân hàng` / `Ví điện tử`), số dư ban đầu (số nguyên VND), màu sắc và biểu tượng chọn từ bộ chuẩn của hệ thống thiết kế. Hệ thống PHẢI giới hạn **tối đa `20` ví chưa lưu trữ** (chặn cả tạo mới lẫn khôi phục khi đã đạt giới hạn kèm thông báo rõ lý do).
- **FR-003**: Hệ thống PHẢI cho phép người dùng chỉnh sửa thông tin ví (tên, số dư ban đầu, màu sắc, biểu tượng). Riêng **loại ví** (`Tiền mặt` / `Ngân hàng` / `Ví điện tử`) chỉ được phép đổi khi ví chưa có bất kỳ giao dịch nào liên kết; sau khi đã có giao dịch, hệ thống PHẢI khóa trường chọn loại ví và hiển thị giải thích rõ lý do.
- **FR-004**: Hệ thống KHÔNG ĐƯỢC phép lưu số dư ban đầu là số âm (`>= 0`); nếu người dùng để trống ô số dư ban đầu, hệ thống PHẢI mặc định lưu giá trị `0 ₫`.
- **FR-005**: Hệ thống PHẢI tự động tính toán và cập nhật số dư hiện tại của từng ví theo thời gian thực dựa trên số dư ban đầu và tất cả giao dịch chưa bị xóa mềm liên quan (`+ thu`, `- chi`, `- chuyển đi`, `+ chuyển đến`), sử dụng số nguyên VND (không dùng số thực). Số dư hiện tại KHÔNG ĐƯỢC phép sửa tay trực tiếp và ĐƯỢC phép âm (hiển thị dấu `-` kèm màu cảnh báo `danger`, không chặn giao dịch).
- **FR-006**: Hệ thống PHẢI cho phép người dùng sắp xếp thứ tự hiển thị của các ví bằng thao tác kéo thả trên cả Android và Web, và lưu bền vững thứ tự mới.
- **FR-007**: Hệ thống PHẢI cho phép người dùng lưu trữ (archive) ví để ẩn khỏi danh sách đang hoạt động và LOẠI số dư của ví đã lưu trữ khỏi **Tổng tài sản**. Đồng thời, hệ thống PHẢI cung cấp bộ lọc/mục **Đã lưu trữ** để người dùng xem lại và **Khôi phục** ví hoặc danh mục đã lưu trữ/ẩn (khi khôi phục ví, số dư được cộng lại vào Tổng tài sản).
- **FR-008**: Hệ thống PHẢI chặn thao tác xóa mềm/xóa ví đối với ví đã có bất kỳ giao dịch nào liên quan, hiển thị thông báo rõ lý do không thể xóa và đề xuất thao tác Lưu trữ thay thế. Đối với ví chưa có giao dịch nào, hệ thống cho phép xóa mềm sau khi người dùng xác nhận qua hộp thoại.
- **FR-009**: Hệ thống PHẢI ngăn chặn tạo mới hoặc đổi tên ví thành tên bị trùng với một ví đang hoạt động khác (chưa lưu trữ, chưa xóa mềm; so sánh sau khi loại bỏ khoảng trắng đầu/cuối và không phân biệt chữ hoa/thường) kèm thông báo lỗi rõ ràng. Khi khôi phục một ví đã lưu trữ mà tên trùng với ví đang hoạt động, hệ thống PHẢI chặn khôi phục và hướng dẫn người dùng đổi tên trước.
- **FR-010**: Hệ thống PHẢI hiển thị danh sách danh mục tách thành hai tab riêng biệt: **Chi** và **Thu**.
- **FR-011**: Hệ thống PHẢI cung cấp sẵn bộ danh mục mặc định cho cả lần mở đầu tiên (khi ngoại tuyến lẫn trực tuyến), trong đó **mỗi loại (Chi và Thu) có đúng một danh mục `"Khác"` mặc định** (tổng cộng 11 danh mục mặc định). Danh mục mặc định KHÔNG ĐƯỢC phép xóa hay đổi loại thu/chi; các danh mục mặc định trừ `"Khác"` PHẢI cho phép ẩn (lưu trữ); riêng danh mục `"Khác"` của cả hai loại KHÔNG ĐƯỢC phép ẩn hoặc xóa.
- **FR-012**: Hệ thống PHẢI cho phép người dùng tạo danh mục tùy chỉnh với tên (bắt buộc, `1–24` ký tự sau khi cắt khoảng trắng đầu/cuối), loại (`Chi` hoặc `Thu`), biểu tượng và màu sắc chọn từ bộ icon và bảng màu chuẩn trong `design-system/spendwise/MASTER.md`.
- **FR-013**: Hệ thống PHẢI cho phép người dùng chỉnh sửa (tên, biểu tượng, màu sắc) và lưu trữ/ẩn danh mục tùy chỉnh. KHÔNG ĐƯỢC phép đổi loại (`Chi` ↔ `Thu`) của danh mục mặc định hoặc danh mục tùy chỉnh đã từng có giao dịch liên kết. Danh mục tùy chỉnh đã từng có giao dịch liên kết KHÔNG ĐƯỢC phép xóa hẳn (chỉ cho phép lưu trữ kèm thông báo rõ lý do); danh mục tùy chỉnh chưa có giao dịch nào được phép xóa mềm sau khi xác nhận.
- **FR-014**: Hệ thống PHẢI ngăn chặn tạo hoặc đổi tên danh mục thành tên bị trùng với một danh mục đang hoạt động khác trong cùng loại (chưa lưu trữ, chưa xóa mềm; so sánh sau khi loại bỏ khoảng trắng đầu/cuối và không phân biệt chữ hoa/thường) kèm thông báo lỗi rõ ràng. Khi khôi phục một danh mục đã lưu trữ mà tên trùng với danh mục đang hoạt động cùng loại, hệ thống PHẢI chặn khôi phục và hướng dẫn người dùng đổi tên trước.
- **FR-015**: Hệ thống PHẢI hỗ trợ đầy đủ 3 trạng thái **đang tải (loading)**, **rỗng (empty kèm hướng dẫn và nút tạo mới)**, và **lỗi (error thân thiện kèm nút thử lại)** trên mọi màn hình ví và danh mục bằng các thành phần giao diện dùng chung của dự án.
- **FR-016**: Hệ thống PHẢI hoạt động đầy đủ ở chế độ **Khách (Guest)** và khi thiết bị **ngoại tuyến (offline)** trên cả Android và Web, đảm bảo dữ liệu được lưu bền vững ngay trên thiết bị người dùng.
- **FR-017**: Hệ thống PHẢI hiển thị nhất quán trên cả **Light mode** và **Dark mode**, đáp ứng bố cục responsive cho màn hình di động (`< 600dp`), tablet (`600–1024dp`) và web màn hình rộng (`> 1024dp`), đồng thời định dạng số tiền chuẩn `1.250.000 ₫` với chữ số thẳng hàng.

### Key Entities *(include if feature involves data)*

- **Ví tiền (`Wallet`)**: Đại diện cho một nguồn tiền của người dùng (ví dụ: tiền mặt trong túi, tài khoản ngân hàng, ví điện tử). Thuộc tính chính: mã định danh duy nhất, chủ sở hữu (để trống nếu là Khách), tên ví, loại ví (`cash` / `bank` / `e_wallet`), số dư ban đầu (số nguyên VND), màu sắc, biểu tượng, trạng thái lưu trữ, thứ tự hiển thị, dấu thời gian tạo/cập nhật/xóa mềm và trạng thái đồng bộ. Số dư hiện tại là giá trị được tính động từ số dư ban đầu và các giao dịch liên quan.
- **Danh mục Thu/Chi (`Category`)**: Nhóm phân loại cho các khoản thu hoặc chi. Thuộc tính chính: mã định danh duy nhất, chủ sở hữu (rỗng đối với danh mục mặc định hệ thống), tên danh mục, loại (`income` / `expense`), biểu tượng, màu sắc, cờ đánh dấu mặc định, trạng thái lưu trữ/ẩn, thứ tự hiển thị, dấu thời gian tạo/cập nhật/xóa mềm và trạng thái đồng bộ.
- **Giao dịch (`Transaction` — chỉ đọc để tính số dư & kiểm tra ràng buộc)**: Dùng để tính động số dư hiện tại của ví và kiểm tra điều kiện có được phép xóa ví hay không (chức năng tạo/sửa/xóa giao dịch nằm ngoài phạm vi đặc tả này).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Người dùng mới có thể tạo ví đầu tiên hoặc một danh mục tùy chỉnh hoàn tất trong dưới `30` giây ở lần thử đầu tiên.
- **SC-002**: Số dư hiện tại của từng ví và tổng tài sản khớp `100%` với kết quả tính toán thủ công từ số dư ban đầu cộng/trừ các giao dịch thu, chi và chuyển khoản chưa xóa mềm (kể cả với giá trị hàng chục tỷ VND).
- **SC-003**: `100%` trường hợp thử xóa ví đã có giao dịch bị chặn an toàn, hiển thị thông báo rõ lý do và không làm mất dữ liệu lịch sử.
- **SC-004**: `100%` trường hợp tạo hoặc sửa danh mục trùng tên trong cùng loại, hoặc tạo/sửa ví trùng tên trong các ví đang hoạt động (không phân biệt hoa/thường và khoảng trắng thừa) bị từ chối với thông báo lỗi dễ hiểu.
- **SC-005**: Thứ tự sắp xếp ví sau khi kéo thả được giữ nguyên `100%` sau khi người dùng đóng và mở lại ứng dụng trên cả Android và Web.
- **SC-006**: `100%` màn hình trong phạm vi tính năng hiển thị đúng ở cả Light mode, Dark mode, màn hình điện thoại và màn hình Web rộng mà không tràn chữ, cắt mất số tiền hay phát sinh lỗi dừng ứng dụng.
- **SC-007**: Toàn bộ thao tác xem, tạo, sửa, ẩn/lưu trữ, sắp xếp và xóa mềm hoạt động trơn tru khi ngắt kết nối mạng (offline) và ở chế độ Khách (Guest).

## Out of Scope

- Tạo, chỉnh sửa, xóa, tìm kiếm hoặc lọc **giao dịch thu/chi/chuyển khoản** (thuộc `specs/011`).
- **Đồng bộ đám mây (Cloud sync)**, đăng ký/đăng nhập và chuyển đổi dữ liệu Guest sang tài khoản (thuộc `specs/001`).
- Thiết lập và thực thi **giao dịch định kỳ** (thuộc `specs/012`).
- Thống kê/biểu đồ chi tiêu theo danh mục và ngân sách theo danh mục (thuộc các spec khác).
- Tải ảnh/chụp biểu tượng tùy chỉnh ngoài bộ biểu tượng và bảng màu chuẩn đã định nghĩa trong `design-system/spendwise/MASTER.md`.
- Đa tiền tệ và quy đổi tỷ giá tự động (giai đoạn này mặc định chỉ dùng đơn vị `VND`).

## Assumptions

- Ứng dụng đã có sẵn hệ thống giao diện (Theme, ColorScheme, TextTheme, Shared Widgets theo `design-system/spendwise/MASTER.md`), khung điều hướng 5 tab, tiện ích định dạng tiền tệ VND và cấu trúc lưu trữ cục bộ ngoại tuyến cho bảng `wallets`, `categories` và `transactions` theo `docs/db-schema.md`.
- Việc mở khu vực Quản lý Ví và Danh mục Thu/Chi có thể được gắn vào luồng điều hướng hiện có (ví dụ: mục trong tab **Cài đặt** và/hoặc nút truy cập nhanh từ tab **Tổng quan**) mà không làm thay đổi kiến trúc 5 tab gốc.
- Bộ danh mục mặc định mở rộng từ 10 danh mục đã seed sẵn theo `MASTER.md` mục 7.2 (`Ăn uống`, `Di chuyển`, `Mua sắm`, `Hóa đơn`, `Giải trí`, `Sức khỏe`, `Giáo dục`, `Lương`, `Thưởng`, `Khác` — Chi) **bổ sung thêm `"Khác"` cho loại Thu** (tổng 11 danh mục mặc định) để đảm bảo mỗi loại Chi/Thu luôn có một danh mục `"Khác"` không thể ẩn. Việc cập nhật `supabase/seed.sql` và dữ liệu seed trong `AppDatabase` sẽ được thực hiện ở bước lập kế hoạch/triển khai.
- Không bổ sung thêm thư viện/package bên thứ ba mới ngoài danh sách đã được phê duyệt trong dự án (ví dụ: kéo thả sắp xếp ví sử dụng khả năng sẵn có của nền tảng).
- Khi tạo mới ví hoặc danh mục trùng tên với một mục đã ẩn/lưu trữ, hệ thống vẫn cho phép tạo mới vì chỉ kiểm tra trùng trong các mục đang hoạt động; nếu sau đó người dùng cố khôi phục mục cũ trùng tên, hệ thống sẽ chặn và hướng dẫn đổi tên trước (`FR-009`, `FR-014`).
- Giới hạn độ dài: tên ví `1–30` ký tự, tên danh mục `1–24` ký tự; tối đa `20` ví chưa lưu trữ; số tiền tối đa phù hợp giới hạn số nguyên an toàn trên cả Android và Web (ví dụ tối đa `999.999.999.999` ₫, đảm bảo đủ cho quy mô cá nhân hàng trăm tỷ).
- Do giao diện được sử dụng trên cả Web và Mobile, thao tác lưu trữ/xóa không phụ thuộc duy nhất vào vuốt ngang (swipe) mà luôn có nút/menu thao tác rõ ràng.

# Feature Specification: Xác thực Tài khoản, Chế độ Guest và Đồng bộ Đám mây

**Feature Branch**: `feat/duong-auth-sync` (Spec Directory: `specs/001-auth-cloud-sync`)

**Created**: 2026-12-20

**Status**: Ready for Implementation

**Input**: User description: "Đăng ký/Đăng nhập bằng Email/Password và Google OAuth, chế độ dùng thử không cần tài khoản (Guest mode) kèm hợp nhất dữ liệu khi đăng nhập, và đồng bộ dữ liệu đám mây hai chiều theo thời gian thực giữa hai thiết bị (Android và Web)."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Dùng thử ngay ở chế độ Guest (Priority: P1)

Người dùng mở ứng dụng SpendWise lần đầu tiên sẽ thấy màn hình chào mừng và xác thực với các lựa chọn rõ ràng: Đăng nhập, Tạo tài khoản mới, Tiếp tục với Google, hoặc "Dùng thử không cần tài khoản" (chế độ Guest). Khi chọn chế độ Guest, người dùng đi thẳng vào không gian làm việc chính để trải nghiệm ứng dụng ngay với bộ danh mục mặc định sẵn có mà không cần nhập thông tin cá nhân hay kết nối mạng. Những lần mở lại ứng dụng sau đó trong trạng thái Guest sẽ vào thẳng không gian làm việc chính. Trong màn hình Cài đặt luôn hiển thị rõ thông báo đang ở chế độ Guest ("Dữ liệu chỉ lưu trên thiết bị này") kèm nút dẫn tới Đăng nhập / Đăng ký để sao lưu và đồng bộ.

**Why this priority**: Giảm tối đa rào cản trải nghiệm ban đầu cho người dùng mới muốn dùng thử ngay cả khi ngoại tuyến, đồng thời tạo cầu nối tự nhiên để người dùng nâng cấp lên tài khoản đám mây sau này.

**Independent Test**: Khởi chạy ứng dụng trên thiết bị chưa có phiên làm việc trước đó, chọn "Dùng thử không cần tài khoản", kiểm tra khả năng vào thẳng màn hình chính khi tắt mạng, đóng và mở lại ứng dụng để xác nhận bỏ qua màn hình chào mừng và hiển thị đúng trạng thái Guest trong Cài đặt.

**Acceptance Scenarios**:

1. **Given** người dùng mở ứng dụng lần đầu và chưa có phiên tài khoản hay phiên Guest nào, **When** màn hình khởi động hoàn tất, **Then** hệ thống hiển thị màn hình chào mừng/xác thực với đầy đủ bốn lựa chọn: Đăng nhập bằng Email/Mật khẩu, Đăng ký tài khoản, Tiếp tục với Google và Dùng thử không cần tài khoản.
2. **Given** người dùng đang ở màn hình chào mừng/xác thực (kể cả khi thiết bị không có mạng), **When** người dùng chọn "Dùng thử không cần tài khoản", **Then** hệ thống kích hoạt chế độ Guest, đưa người dùng vào màn hình chính với bộ danh mục mặc định hệ thống sẵn sàng và lưu mọi thao tác cục bộ trên thiết bị.
3. **Given** người dùng đã kích hoạt chế độ Guest ở phiên trước, **When** người dùng đóng và mở lại ứng dụng, **Then** ứng dụng đi thẳng vào màn hình chính mà không hiển thị lại màn hình chào mừng.
4. **Given** người dùng đang sử dụng ở chế độ Guest, **When** người dùng mở màn hình Cài đặt, **Then** hệ thống hiển thị trạng thái rõ ràng cho biết đang dùng chế độ Guest ("Dữ liệu chỉ lưu trên thiết bị này") kèm hành động Đăng nhập / Đăng ký để sao lưu và đồng bộ đám mây.

---

### User Story 2 - Đăng ký và Đăng nhập bằng Email/Password (Priority: P1)

Người dùng có thể tạo tài khoản mới bằng Email, Mật khẩu (tối thiểu 8 ký tự), Xác nhận mật khẩu và Tên hiển thị (tùy chọn), hoặc đăng nhập bằng tài khoản Email/Mật khẩu đã có. Biểu mẫu kiểm tra tính hợp lệ ngay tại trường nhập trước khi gửi, hỗ trợ ẩn/hiện mật khẩu và hiển thị thông báo tiếng Việt dễ hiểu khi email không hợp lệ, mật khẩu yếu, sai thông tin hoặc email đã tồn tại. Nếu hệ thống đang yêu cầu xác minh email, người dùng nhận được màn hình hướng dẫn xác minh kèm tùy chọn gửi lại email; nếu cho phép truy cập ngay, người dùng vào thẳng màn hình chính. Phiên đăng nhập được duy trì qua các lần mở lại ứng dụng (kể cả khi khởi động ngoại tuyến), và người dùng có thể dùng chức năng "Quên mật khẩu" khi cần khôi phục quyền truy cập.

**Why this priority**: Đăng ký/đăng nhập bằng Email và Mật khẩu là phương thức xác thực phổ biến, độc lập trên mọi thiết bị cho người dùng muốn bảo vệ và đồng bộ dữ liệu tài chính cá nhân.

**Independent Test**: Thực hiện luồng đăng ký mới, kiểm tra các trường hợp nhập sai định dạng, đăng ký thành công, đăng nhập bằng tài khoản vừa tạo, đóng/mở lại ứng dụng khi ngoại tuyến để kiểm tra giữ phiên, và kiểm tra luồng "Quên mật khẩu".

**Acceptance Scenarios**:

1. **Given** người dùng đang ở màn hình Đăng ký, **When** người dùng nhập email sai định dạng, mật khẩu dưới 8 ký tự hoặc mật khẩu xác nhận không khớp, **Then** biểu mẫu hiển thị lỗi hướng dẫn cụ thể bằng tiếng Việt ngay tại trường tương ứng và không gửi yêu cầu đăng ký.
2. **Given** người dùng nhập thông tin đăng ký hợp lệ và gửi yêu cầu, **When** tài khoản được tạo thành công, **Then** nếu môi trường yêu cầu xác minh email, hệ thống chuyển tới màn hình chờ xác nhận kèm nút "Gửi lại email xác minh"; nếu cho phép đăng nhập ngay, hệ thống tạo hồ sơ mặc định và đưa người dùng vào màn hình chính.
3. **Given** người dùng đang ở màn hình Đăng nhập, **When** người dùng nhập email và mật khẩu (có thể bật/tắt ẩn hiện mật khẩu) và nhấn Đăng nhập, **Then** nút chuyển sang trạng thái đang xử lý để chống bấm lặp; nếu đúng thông tin, người dùng vào màn hình chính; nếu sai thông tin hoặc email đã trùng theo phương thức khác, hệ thống báo lỗi tiếng Việt thân thiện.
4. **Given** người dùng đã đăng nhập thành công trước đó, **When** người dùng đóng và mở lại ứng dụng (kể cả khi thiết bị đang ngoại tuyến), **Then** hệ thống giữ nguyên phiên đăng nhập và mở thẳng vào màn hình chính với dữ liệu đã lưu trên thiết bị.
5. **Given** người dùng chọn "Quên mật khẩu" và nhập địa chỉ email đã đăng ký, **When** người dùng gửi yêu cầu khôi phục, **Then** hệ thống gửi hướng dẫn đặt lại mật khẩu qua email và hiển thị thông báo xác nhận rõ ràng (hoặc hướng dẫn yêu cầu lại nếu liên kết khôi phục đã hết hạn/không hợp lệ).

---

### User Story 3 - Đăng nhập nhanh bằng tài khoản Google (Google OAuth) (Priority: P1)

Trên cả thiết bị di động (Android) và trình duyệt web (Web), người dùng có thể nhấn nút "Tiếp tục với Google" trên màn hình xác thực (hoặc trong luồng nâng cấp từ Guest tại Cài đặt) để đăng nhập hoặc tạo tài khoản mới bằng tài khoản Google hiện có. Ở lần đăng nhập đầu tiên bằng Google, hệ thống tự động khởi tạo hồ sơ người dùng dựa trên tên hiển thị từ Google (hoặc tên mặc định hợp lý nếu không có tên). Nếu người dùng hủy giữa chừng, từ chối quyền hoặc mất kết nối, ứng dụng trở về trạng thái sạch ban đầu mà không bị treo tải hay văng lỗi.

**Why this priority**: Rút ngắn quy trình tạo tài khoản và đăng nhập xuống còn một chạm trên cả di động và web, nâng cao tỷ lệ người dùng kích hoạt đồng bộ đám mây.

**Independent Test**: Nhấn "Tiếp tục với Google" trên cả Android và Web với tài khoản Google mới và tài khoản Google đã từng sử dụng; thử bấm Hủy tại màn hình chọn tài khoản Google để xác nhận ứng dụng phục hồi trạng thái bình thường.

**Acceptance Scenarios**:

1. **Given** người dùng đang ở màn hình xác thực trên Android hoặc Web, **When** người dùng chọn "Tiếp tục với Google" và hoàn tất chấp thuận với một tài khoản Google mới, **Then** tài khoản được đăng ký và đăng nhập thành công, hồ sơ cá nhân được khởi tạo tự động và người dùng vào thẳng màn hình chính.
2. **Given** người dùng chọn "Tiếp tục với Google" bằng tài khoản Google đã tồn tại, **When** quá trình xác thực hoàn tất, **Then** người dùng được đăng nhập vào đúng tài khoản đó và dữ liệu đám mây của tài khoản bắt đầu được tải về thiết bị.
3. **Given** người dùng đang trong quá trình xác thực Google, **When** người dùng hủy chọn tài khoản, từ chối cấp quyền hoặc gặp sự cố mạng, **Then** trạng thái đang tải kết thúc ngay, không có dữ liệu lỗi nào được tạo và người dùng quay lại màn hình xác thực kèm thông báo nhẹ nhàng bằng tiếng Việt.

---

### User Story 4 - Nâng cấp từ Guest lên tài khoản và hợp nhất dữ liệu (Priority: P2)

Người dùng đang ở chế độ Guest và đã tạo sẵn dữ liệu cá nhân trên thiết bị (ví, danh mục tự tạo, giao dịch, quy tắc định kỳ, ngân sách, mục tiêu tiết kiệm, hóa đơn chia tiền, lịch sử trò chuyện trợ lý AI) có thể chọn Đăng ký hoặc Đăng nhập (qua Email/Mật khẩu hoặc Google OAuth) từ màn hình Cài đặt. Toàn bộ dữ liệu cá nhân đã tạo ở chế độ Guest được giữ nguyên, gán quyền sở hữu cho tài khoản vừa đăng nhập và đẩy lên đám mây, trong khi danh mục mặc định dùng chung của hệ thống không bị nhân bản hay chiếm quyền. Nếu tài khoản vừa đăng nhập đã có dữ liệu trên đám mây từ thiết bị khác, cả dữ liệu Guest cục bộ và dữ liệu đám mây đều được hợp nhất an toàn mà không ghi đè mất các mục riêng biệt.

**Why this priority**: Người dùng thường thử ghi chép trước ở chế độ Guest rồi mới tạo tài khoản; mất dữ liệu khi đăng nhập sẽ làm giảm nghiêm trọng niềm tin vào ứng dụng quản lý tài chính.

**Independent Test**: Ở chế độ Guest, tạo vài ví, danh mục riêng và giao dịch; sau đó vào Cài đặt thực hiện đăng ký tài khoản mới (và thử một trường hợp khác là đăng nhập vào tài khoản đã có sẵn dữ liệu trên đám mây); kiểm tra toàn bộ bản ghi Guest vẫn hiển thị, được đồng bộ lên đám mây và không có danh mục mặc định bị trùng lặp.

**Acceptance Scenarios**:

1. **Given** người dùng đang ở chế độ Guest với các bản ghi tài chính cá nhân đã lưu cục bộ, **When** người dùng đăng ký tài khoản mới (Email/Mật khẩu hoặc Google) từ Cài đặt, **Then** toàn bộ bản ghi cá nhân ở chế độ Guest được gắn cho tài khoản mới và đồng bộ lên đám mây, đồng thời bộ danh mục mặc định hệ thống vẫn giữ nguyên không bị trùng lặp.
2. **Given** người dùng đang ở chế độ Guest có dữ liệu cục bộ và đăng nhập vào một tài khoản đã từng có dữ liệu trên đám mây, **When** quá trình đăng nhập hoàn tất, **Then** ứng dụng gán tài khoản cho dữ liệu Guest để đẩy lên đám mây và kéo dữ liệu đám mây sẵn có về thiết bị sao cho cả hai tập bản ghi riêng biệt đều được bảo toàn.
3. **Given** người dùng vừa đăng nhập từ chế độ Guest nhưng kết nối mạng bị gián đoạn ngay khi bắt đầu đồng bộ, **When** thao tác chuyển đổi hoàn tất ở cục bộ, **Then** toàn bộ bản ghi đã gắn cho tài khoản vẫn được giữ an toàn trên thiết bị ở trạng thái chờ đồng bộ và tự động đẩy lên đám mây ngay khi có mạng trở lại.

---

### User Story 5 - Đồng bộ dữ liệu đám mây hai chiều & thời gian thực giữa nhiều thiết bị (Priority: P2)

Khi người dùng đăng nhập cùng một tài khoản trên nhiều thiết bị (ví dụ Thiết bị A trên Android và Thiết bị B trên Web), mọi thao tác thêm, chỉnh sửa hoặc xóa bản ghi tài chính cá nhân trên một thiết bị sẽ tự động đẩy lên đám mây và xuất hiện gần như tức thì trên thiết bị còn lại khi đang trực tuyến mà không cần tải lại thủ công. Khi thao tác lúc ngoại tuyến, mọi thay đổi vẫn lưu ngay tại thiết bị và tự động đồng bộ hai chiều khi mạng khôi phục, khi người dùng quay lại ứng dụng từ nền, hoặc khi bấm "Đồng bộ ngay" trong Cài đặt. Xung đột chỉnh sửa đồng thời trên cùng một bản ghi được giải quyết nhất quán theo nguyên tắc bản ghi có thời điểm cập nhật mới hơn thắng (Last-Write-Wins), luôn tuân thủ thứ tự phụ thuộc cha-con (ví và danh mục trước giao dịch, mục tiêu tiết kiệm trước đóng góp, chia tiền trước thành viên tham gia) để tránh lỗi tham chiếu và sai lệch số dư. Cài đặt luôn hiển thị minh bạch trạng thái đồng bộ.

**Why this priority**: Đồng bộ hai chiều theo thời gian thực giữa di động và web là năng lực cốt lõi để người dùng quản lý chi tiêu liền mạch trên nhiều thiết bị mà vẫn duy trì khả năng dùng mượt khi ngoại tuyến.

**Independent Test**: Đăng nhập cùng một tài khoản trên Android và Web; thực hiện thêm/sửa/xóa bản ghi khi cả hai đang online để kiểm tra cập nhật thời gian thực; ngắt mạng một thiết bị, thêm/sửa bản ghi rồi bật mạng lại để xác nhận tự đồng bộ; sửa cùng một bản ghi ở hai nơi để kiểm tra quy tắc bản mới hơn thắng và kiểm tra chỉ báo trạng thái đồng bộ trong Cài đặt.

**Acceptance Scenarios**:

1. **Given** Thiết bị A (Android) và Thiết bị B (Web) đang đăng nhập cùng tài khoản và kết nối mạng ổn định, **When** người dùng tạo mới hoặc chỉnh sửa một bản ghi tài chính trên Thiết bị A, **Then** thay đổi được đồng bộ lên đám mây và tự động hiển thị trên Thiết bị B trong thời gian thực mà không cần tải lại ứng dụng.
2. **Given** người dùng đã đăng nhập trên Thiết bị A nhưng thiết bị đang ngoại tuyến, **When** người dùng tạo, sửa hoặc xóa bản ghi tài chính, **Then** thay đổi có hiệu lực ngay trên Thiết bị A, bộ đếm thay đổi chờ đồng bộ tăng tương ứng trong Cài đặt, và khi Thiết bị A có mạng trở lại (hoặc quay lại ứng dụng từ nền / nhấn "Đồng bộ ngay"), hệ thống tự động đẩy thay đổi lên đám mây và kéo các thay đổi mới từ đám mây về.
3. **Given** một bản ghi đang hiển thị trên cả Thiết bị A và Thiết bị B, **When** người dùng xóa bản ghi đó trên Thiết bị A, **Then** trạng thái xóa được đồng bộ lên đám mây và bản ghi đó biến mất khỏi danh sách hiển thị đang hoạt động trên Thiết bị B.
4. **Given** cùng một bản ghi bị chỉnh sửa độc lập trên hai thiết bị khi ngoại tuyến trước khi đồng bộ, **When** cả hai thiết bị kết nối lại và đồng bộ với đám mây, **Then** hệ thống áp dụng quy tắc bản cập nhật có dấu thời gian mới hơn thắng (Last-Write-Wins) để cả hai thiết bị hội tụ về cùng một trạng thái dữ liệu nhất quán mà không bị trùng bản ghi hay hỏng liên kết cha-con.
5. **Given** người dùng mở màn hình Cài đặt khi đã đăng nhập, **When** người dùng xem mục Tài khoản & Đồng bộ, **Then** màn hình hiển thị đúng một trong các trạng thái rõ ràng: Đã đồng bộ (kèm mốc thời gian đồng bộ gần nhất), Đang đồng bộ, Đang ngoại tuyến / Chờ đồng bộ (kèm số lượng mục chờ), hoặc Lỗi đồng bộ (kèm thông báo dễ hiểu và nút thử lại "Đồng bộ ngay").
6. **Given** người dùng đăng nhập cùng tài khoản trên một thiết bị hoàn toàn mới chưa có dữ liệu cá nhân, **When** phiên đồng bộ đầu tiên hoàn tất, **Then** toàn bộ dữ liệu đang hoạt động trên đám mây của tài khoản được tải về đầy đủ theo đúng thứ tự phụ thuộc mà không làm trùng lặp bộ danh mục mặc định.

---

### User Story 6 - Quản lý hồ sơ cá nhân và Đăng xuất an toàn (Priority: P3)

Người dùng đã đăng nhập có thể vào màn hình Cài đặt để xem thông tin tài khoản (tên hiển thị, địa chỉ email, phương thức đăng nhập, đơn vị tiền tệ mặc định) và chỉnh sửa tên hiển thị của mình để thay đổi đó đồng bộ sang các thiết bị khác. Khi người dùng chọn Đăng xuất, ứng dụng kiểm tra xem còn thay đổi ngoại tuyến nào chưa đồng bộ lên đám mây hay không: nếu đã đồng bộ hết, hệ thống kết thúc phiên, dọn sạch toàn bộ dữ liệu tài chính cá nhân của tài khoản đó khỏi bộ nhớ thiết bị (nhưng giữ lại danh mục mặc định hệ thống và tùy chọn giao diện cục bộ của thiết bị) rồi quay về màn hình chào mừng/xác thực; nếu vẫn còn dữ liệu chưa đồng bộ, hệ thống cảnh báo rõ và cho người dùng chọn cách xử lý an toàn trước khi đăng xuất.

**Why this priority**: Hoàn thiện vòng đời tài khoản, cho phép tùy biến thông tin hồ sơ và ngăn rò rỉ hoặc mất dữ liệu khi đăng xuất hoặc đổi tài khoản trên cùng thiết bị.

**Independent Test**: Vào Cài đặt xem thông tin tài khoản, đổi tên hiển thị và kiểm tra tên mới xuất hiện trên thiết bị thứ hai; đăng xuất khi đã đồng bộ hết và xác nhận đăng nhập tài khoản khác không thấy dữ liệu của tài khoản trước; tạo một bản ghi khi mất mạng rồi bấm Đăng xuất để kiểm tra cảnh báo ba lựa chọn.

**Acceptance Scenarios**:

1. **Given** người dùng đã đăng nhập và mở màn hình Cài đặt, **When** người dùng xem mục hồ sơ và cập nhật tên hiển thị mới, **Then** tên hiển thị mới được lưu cục bộ ngay lập tức và đồng bộ lên đám mây để hiển thị thống nhất trên các thiết bị khác của cùng tài khoản.
2. **Given** người dùng đã đăng nhập và không còn thay đổi nào chờ đồng bộ, **When** người dùng nhấn Đăng xuất và xác nhận, **Then** phiên đăng nhập kết thúc, toàn bộ dữ liệu cá nhân của tài khoản trên thiết bị được dọn sạch (trong khi danh mục mặc định hệ thống và tùy chọn giao diện cục bộ như chế độ sáng/tối vẫn giữ nguyên) và ứng dụng quay về màn hình chào mừng/xác thực.
3. **Given** người dùng đã đăng nhập nhưng đang có thay đổi cục bộ chưa được đồng bộ lên đám mây, **When** người dùng nhấn Đăng xuất, **Then** ứng dụng hiển thị cảnh báo nêu rõ số lượng thay đổi chưa đồng bộ cùng ba lựa chọn: "Đồng bộ ngay rồi đăng xuất", "Hủy" (ở lại phiên hiện tại), hoặc "Đăng xuất và bỏ thay đổi chưa đồng bộ".

---

### Edge Cases

- **Môi trường đám mây chưa cấu hình hoặc ngừng hoạt động khi khởi chạy**: Chế độ Guest và mọi dữ liệu cục bộ trên thiết bị vẫn hoạt động bình thường không bị chặn; các nút Đăng nhập/Đăng ký/Google/Đồng bộ hiển thị trạng thái tạm thời không khả dụng kèm thông báo thân thiện bằng tiếng Việt, không crash ứng dụng.
- **Mở ứng dụng khi hoàn toàn ngoại tuyến với phiên đã đăng nhập từ trước**: Ứng dụng vẫn mở thẳng vào màn hình chính với dữ liệu đã đồng bộ trước đó, hiển thị chỉ báo trạng thái ngoại tuyến trong Cài đặt và tự đồng bộ khi có mạng.
- **Mất kết nối giữa lúc đăng nhập, đăng ký hoặc giữa phiên đồng bộ**: Tác vụ mạng tự ngắt sau thời gian chờ giới hạn, hiển thị thông báo thân thiện, giữ nguyên dữ liệu đã ghi cục bộ ở trạng thái chờ và cho phép thử lại sạch sẽ mà không tạo bản ghi trùng lặp.
- **Hủy cửa sổ Google OAuth hoặc trình duyệt chặn cửa sổ bật lên trên Web**: Trạng thái đang xử lý dừng lại ngay, không để nút bị khóa cứng, trả người dùng về màn hình xác thực kèm hướng dẫn kiểm tra hoặc thử lại.
- **Đăng ký trùng email đã tồn tại hoặc xung đột phương thức xác thực**: Hệ thống thông báo rõ ràng bằng tiếng Việt để người dùng chuyển sang đăng nhập hoặc khôi phục mật khẩu mà không làm lộ dữ liệu nhạy cảm hay trạng thái hệ thống nội bộ.
- **Liên kết đặt lại mật khẩu hoặc xác minh email hết hạn/không hợp lệ**: Ứng dụng thông báo rõ ràng lý do và cung cấp nút yêu cầu gửi lại email mới.
- **Xung đột xóa trên thiết bị này và chỉnh sửa trên thiết bị khác**: Giải quyết nhất quán theo bản cập nhật có dấu thời gian mới hơn thắng, đồng thời bảo đảm ràng buộc phụ thuộc cha-con (ví dụ không tạo giao dịch mồ côi khi ví cha đã bị xóa) để số dư và màn hình liên quan luôn ổn định.
- **Đổi sang tài khoản khác trên cùng thiết bị**: Sau khi Tài khoản A đăng xuất và Tài khoản B đăng nhập trên cùng máy, Tài khoản B chỉ thấy dữ liệu của chính Tài khoản B và không bị trộn hay đẩy nhầm bất kỳ bản ghi nào của Tài khoản A lên đám mây.
- **Đồng bộ lần đầu với lượng dữ liệu lớn trên thiết bị mới**: Tiến trình tải dữ liệu diễn ra bất đồng bộ không làm đơ giao diện, hiển thị tiến trình/trạng thái đồng bộ rõ ràng và không nhân bản danh mục mặc định hệ thống.
- **Thích ứng giao diện Light/Dark và Mobile/Web**: Toàn bộ màn hình xác thực, xác minh, khôi phục mật khẩu, thẻ tài khoản và hộp thoại cảnh báo đồng bộ hiển thị rõ ràng, đủ độ tương phản ở cả chế độ Sáng/Tối trên cả màn hình điện thoại hẹp lẫn trình duyệt Web màn hình rộng.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Hệ thống PHẢI hiển thị màn hình chào mừng và xác thực khi người dùng mở ứng dụng lần đầu chưa có phiên tài khoản hoặc phiên Guest đang hoạt động, cung cấp rõ các lựa chọn: Đăng nhập bằng Email/Mật khẩu, Đăng ký tài khoản, Tiếp tục với Google và Dùng thử không cần tài khoản (Guest).
- **FR-002**: Hệ thống PHẢI ghi nhớ trạng thái phiên hiện tại giữa các lần khởi động lại ứng dụng: người dùng đã đăng nhập hoặc đã chọn chế độ Guest PHẢI được điều hướng thẳng vào không gian làm việc chính (kể cả khi đang ngoại tuyến).
- **FR-003**: Hệ thống PHẢI cho phép người dùng ở chế độ Guest sử dụng toàn bộ tính năng cục bộ của ứng dụng với bộ danh mục mặc định hệ thống mà không yêu cầu đăng ký hay kết nối mạng.
- **FR-004**: Hệ thống PHẢI hiển thị rõ trong màn hình Cài đặt khi người dùng đang ở chế độ Guest ("Dữ liệu chỉ lưu trên thiết bị này") kèm nút kêu gọi hành động Đăng nhập hoặc Đăng ký để sao lưu và đồng bộ.
- **FR-005**: Hệ thống PHẢI hỗ trợ đăng ký tài khoản bằng Email, Mật khẩu (tối thiểu 8 ký tự), Xác nhận mật khẩu và Tên hiển thị (tùy chọn), kèm kiểm tra hợp lệ trực tiếp trên từng trường nhập trước khi gửi yêu cầu.
- **FR-006**: Hệ thống PHẢI xử lý rõ cả hai tình huống sau khi đăng ký Email/Mật khẩu: vào thẳng màn hình chính nếu không yêu cầu xác minh email trước, hoặc chuyển đến màn hình chờ xác minh email kèm hướng dẫn và chức năng gửi lại email xác nhận.
- **FR-007**: Hệ thống PHẢI hỗ trợ đăng nhập bằng Email/Mật khẩu với tùy chọn ẩn/hiện mật khẩu, trạng thái đang xử lý chống bấm gửi nhiều lần và thông báo lỗi tiếng Việt dễ hiểu khi sai thông tin xác thực.
- **FR-008**: Hệ thống PHẢI cung cấp luồng "Quên mật khẩu" cho phép người dùng nhập email để nhận hướng dẫn đặt lại mật khẩu và nhận phản hồi rõ ràng về kết quả gửi hoặc khi liên kết đặt lại không hợp lệ/hết hạn.
- **FR-009**: Hệ thống PHẢI hỗ trợ đăng ký và đăng nhập một chạm bằng tài khoản Google (Google OAuth) hoạt động thống nhất trên cả ứng dụng di động Android và trình duyệt Web.
- **FR-010**: Hệ thống PHẢI xử lý an toàn trường hợp người dùng hủy xác thực Google, từ chối quyền hoặc trình duyệt chặn luồng chuyển hướng/cửa sổ bật lên bằng cách tắt trạng thái chờ ngay lập tức và trả về màn hình xác thực không kèm lỗi nghiêm trọng.
- **FR-011**: Hệ thống PHẢI tự động đảm bảo mỗi tài khoản sau khi đăng ký hoặc đăng nhập lần đầu có một hồ sơ cá nhân mặc định (lấy tên hiển thị từ thông tin đăng ký hoặc tài khoản Google, hoặc giá trị mặc định hợp lý nếu trống; đơn vị tiền tệ mặc định VND; ngôn ngữ mặc định tiếng Việt).
- **FR-012**: Hệ thống PHẢI cho phép người dùng đã đăng nhập xem thông tin nhận dạng tài khoản (tên hiển thị, email, phương thức đăng nhập, đơn vị tiền tệ mặc định) và chỉnh sửa tên hiển thị trong Cài đặt, đồng thời đồng bộ thay đổi hồ sơ này sang các thiết bị khác.
- **FR-013**: Khi người dùng đang ở chế độ Guest và thực hiện đăng ký mới hoặc đăng nhập thành công (bằng Email/Mật khẩu hoặc Google OAuth), hệ thống PHẢI gán quyền sở hữu toàn bộ bản ghi tài chính cá nhân cục bộ hiện có cho tài khoản vừa đăng nhập, giữ nguyên bộ danh mục mặc định hệ thống ở trạng thái dùng chung không nhân bản và đánh dấu dữ liệu sẵn sàng đồng bộ lên đám mây.
- **FR-014**: Khi tài khoản đăng nhập từ chế độ Guest đã có dữ liệu trên đám mây từ trước, hệ thống PHẢI hợp nhất giữ lại cả các bản ghi vừa chuyển đổi từ Guest và các bản ghi hiện có trên đám mây mà không tự ý xóa bỏ các mục riêng biệt.
- **FR-015**: Hệ thống PHẢI thực hiện đồng bộ hai chiều (đẩy thay đổi cục bộ lên đám mây và kéo thay đổi mới từ đám mây về thiết bị) cho toàn bộ các loại dữ liệu tài chính cá nhân của người dùng gồm: hồ sơ cá nhân, ví tiền, danh mục tùy chỉnh, quy tắc giao dịch định kỳ, giao dịch, ngân sách, mục tiêu tiết kiệm, đóng góp tiết kiệm, hóa đơn chia tiền, thành viên chia tiền và lịch sử trò chuyện trợ lý AI.
- **FR-016**: Hệ thống PHẢI thực hiện đẩy và kéo dữ liệu đồng bộ theo đúng thứ tự phụ thuộc cha-con để mọi bản ghi con luôn có bản ghi cha hợp lệ đi trước trên cả đám mây và thiết bị.
- **FR-017**: Hệ thống PHẢI duy trì cập nhật thay đổi từ xa theo thời gian thực khi người dùng đã đăng nhập và đang trực tuyến, tự động áp dụng thay đổi mới từ thiết bị khác lên thiết bị hiện tại mà không yêu cầu người dùng tải lại thủ công.
- **FR-018**: Hệ thống PHẢI tự động kích hoạt chu trình đồng bộ tại các thời điểm: ngay sau khi đăng nhập thành công, khi mạng khôi phục sau ngoại tuyến, khi ứng dụng quay lại tiền cảnh và khi người dùng nhấn nút đồng bộ thủ công "Đồng bộ ngay" trong Cài đặt.
- **FR-019**: Hệ thống PHẢI lan truyền thao tác xóa bản ghi (xóa mềm) giữa các thiết bị để bản ghi đã xóa trên một thiết bị biến mất khỏi danh sách đang hoạt động trên mọi thiết bị khác của cùng tài khoản; đồng thời giải quyết xung đột chỉnh sửa đồng thời trên cùng bản ghi theo nguyên tắc bản có dấu thời gian cập nhật mới hơn thắng (Last-Write-Wins) và đánh dấu trạng thái bất thường an toàn nếu phát hiện xung đột đặc biệt không thể tự hòa giải.
- **FR-020**: Hệ thống PHẢI hiển thị chỉ báo trạng thái đồng bộ minh bạch trong màn hình Cài đặt gồm tối thiểu 4 trạng thái: Đã đồng bộ (kèm thời điểm đồng bộ gần nhất), Đang đồng bộ, Ngoại tuyến / Đang chờ đồng bộ (kèm số lượng thay đổi chờ), và Lỗi đồng bộ (kèm mô tả thân thiện và nút thử lại).
- **FR-021**: Trước khi hoàn tất đăng xuất cho người dùng đã đăng nhập, nếu vẫn còn thay đổi cục bộ chưa đồng bộ, hệ thống PHẢI cảnh báo rõ số lượng thay đổi chưa đồng bộ và cung cấp ba lựa chọn: đồng bộ ngay rồi đăng xuất, hủy đăng xuất, hoặc đăng xuất và bỏ các thay đổi chưa đồng bộ.
- **FR-022**: Khi người dùng hoàn tất đăng xuất, hệ thống PHẢI kết thúc phiên xác thực, xóa sạch toàn bộ dữ liệu tài chính cá nhân của tài khoản đó khỏi bộ nhớ cục bộ trên thiết bị (giữ nguyên danh mục mặc định dùng chung của hệ thống và các cài đặt riêng của thiết bị như chế độ hiển thị Sáng/Tối), và đưa người dùng về màn hình chào mừng/xác thực.
- **FR-023**: Mọi thao tác xác thực và đồng bộ qua mạng PHẢI có giới hạn thời gian chờ (timeout), cơ chế thử lại giới hạn đối với lỗi mạng tạm thời, xử lý ngoại lệ đầy đủ với thông báo tiếng Việt thân thiện (tuyệt đối không hiển thị lỗi thô của hệ thống), và thoái lui an toàn về chế độ cục bộ khi dịch vụ đám mây chưa sẵn sàng hoặc không phản hồi.
- **FR-024**: Toàn bộ màn hình và hộp thoại của tính năng xác thực, hồ sơ và đồng bộ PHẢI hỗ trợ đầy đủ cả chế độ Sáng (Light) lẫn Tối (Dark) và bố cục đáp ứng hợp lý trên cả kích thước màn hình di động Android lẫn trình duyệt Web.

### Key Entities *(include if feature involves data)*

- **Tài khoản Người dùng (User Account)**: Danh tính xác thực gắn với địa chỉ email và phương thức đăng nhập (Email/Mật khẩu hoặc Google), đóng vai trò chủ sở hữu của toàn bộ dữ liệu tài chính đồng bộ và quyết định quyền truy cập phiên làm việc trên thiết bị.
- **Hồ sơ Cá nhân (User Profile)**: Thông tin cá nhân gắn với mỗi tài khoản gồm tên hiển thị, đơn vị tiền tệ mặc định (VND), ngôn ngữ/khu vực mặc định và trạng thái đồng bộ giữa các thiết bị.
- **Phiên Guest (Guest Session)**: Trạng thái sử dụng không cần tài khoản trên một thiết bị cụ thể, cho phép tạo và quản lý toàn bộ dữ liệu tài chính cục bộ trước khi chuyển giao cho một tài khoản thực.
- **Bản ghi Tài chính Đồng bộ (Syncable Financial Records)**: Tập hợp các thực thể dữ liệu người dùng (ví, danh mục cá nhân, quy tắc định kỳ, giao dịch, ngân sách, mục tiêu tiết kiệm, đóng góp mục tiêu, chia tiền nhóm, người tham gia chia tiền, tin nhắn trợ lý AI) mang thông tin định danh chủ sở hữu, mốc thời gian tạo/cập nhật/xóa mềm và trạng thái đồng bộ cục bộ (đang chờ, đã đồng bộ, xung đột).
- **Trạng thái Đồng bộ (Sync Status Summary)**: Tóm tắt trạng thái đồng bộ hiện hành của thiết bị (đã đồng bộ kèm thời điểm gần nhất, đang đồng bộ, ngoại tuyến với số lượng thay đổi chờ đẩy, hoặc lỗi đồng bộ gần nhất) dùng để hiển thị minh bạch cho người dùng.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Người dùng mới mở ứng dụng lần đầu có thể bắt đầu dùng thử ở chế độ Guest chỉ với 1 lần chạm trong dưới 10 giây mà không cần nhập email hay thông tin cá nhân.
- **SC-002**: Người dùng có thể hoàn tất đăng ký Email/Mật khẩu (khi không yêu cầu bước chờ xác nhận email ngoài ứng dụng) hoặc đăng nhập bằng Google OAuth để vào không gian làm việc chính trong dưới 45 giây ở điều kiện mạng bình thường.
- **SC-003**: 100% bản ghi tài chính cá nhân đã tạo trong chế độ Guest được giữ nguyên và hợp nhất sang tài khoản sau khi đăng ký hoặc đăng nhập, với 0 danh mục mặc định bị trùng lặp.
- **SC-004**: Khi hai thiết bị (Android và Web) cùng trực tuyến và đăng nhập chung tài khoản, các thao tác thêm, sửa, xóa bản ghi trên thiết bị nguồn được đồng bộ và hiển thị trên thiết bị đích trong vòng dưới 5 giây ở ít nhất 95% trường hợp thử nghiệm mạng bình thường.
- **SC-005**: 100% thay đổi phát sinh trong thời gian ngoại tuyến được lưu an toàn tại thiết bị và tự động đồng bộ hoàn tất trong vòng dưới 15 giây sau khi khôi phục kết nối mạng mà không tạo bản ghi trùng lặp.
- **SC-006**: 100% dữ liệu tài chính cá nhân của tài khoản cũ bị xóa khỏi giao diện và bộ nhớ cục bộ ngay khi đăng xuất, đảm bảo tài khoản khác đăng nhập tiếp theo trên cùng thiết bị nhìn thấy 0 bản ghi từ người dùng trước.
- **SC-007**: Không xảy ra lỗi treo hoặc sập ứng dụng trên cả hai nền tảng Android và Web (cả Light mode và Dark mode) trong tất cả các kịch bản sự cố: khởi động ngoại tuyến, mất mạng giữa chừng, hủy đăng nhập Google, nhập sai thông tin xác thực hoặc môi trường đám mây chưa cấu hình.

## Assumptions

- Việc bật hay tắt yêu cầu xác minh email sau khi đăng ký Email/Mật khẩu phụ thuộc vào cấu hình dịch vụ xác thực đám mây của nhóm; ứng dụng được thiết kế hỗ trợ trơn tru cả hai chế độ (chuyển màn hình chờ xác minh kèm nút gửi lại nếu bật xác minh, hoặc vào thẳng ứng dụng nếu tắt).
- Độ dài mật khẩu tối thiểu mặc định là 8 ký tự để cân bằng tính bảo mật và sự thuận tiện cho người dùng phổ thông.
- Tại một thời điểm trên một thiết bị chỉ có tối đa một phiên đang hoạt động (hoặc một phiên Guest, hoặc một tài khoản đã đăng nhập); muốn đổi tài khoản khác cần đăng xuất tài khoản hiện tại trước.
- Dữ liệu tạo trong phiên Guest được gán cho tài khoản đầu tiên thực hiện đăng ký hoặc đăng nhập thành công từ phiên Guest đó.
- Các tùy chọn thuần cục bộ của thiết bị (như chế độ hiển thị Sáng/Tối và cấu hình khóa bảo mật thiết bị trong tính năng bảo mật riêng) không đồng bộ lên đám mây và được giữ lại khi đăng xuất tài khoản.
- Việc tải lên/tải xuống tệp ảnh hóa đơn vật lý lên kho lưu trữ tệp đám mây nằm ngoài phạm vi của đặc tả này và sẽ đi cùng tính năng quét hóa đơn/đính kèm ảnh giao dịch; đặc tả hiện tại đồng bộ đầy đủ siêu dữ liệu đường dẫn đính kèm trong bản ghi giao dịch.
- Xử lý xung đột đồng bộ phiên bản đầu tiên áp dụng tự động Last-Write-Wins (không dựng màn hình ghép thủ công từng trường cho người dùng); nếu có ngoại lệ đặc biệt không thể tự áp dụng, bản ghi được đánh dấu trạng thái xung đột an toàn để tránh ghi đè sai dữ liệu.
- Các tính năng sau nằm ngoài phạm vi `001-auth-cloud-sync`: xóa vĩnh viễn tài khoản người dùng khỏi hệ thống, xác thực hai lớp (2FA/OTP SMS), các nhà cung cấp đăng nhập xã hội khác ngoài Google, và giao diện quản lý nghiệp vụ chi tiết (ví, giao dịch, thống kê, ngân sách, AI) do các phân hệ khác phụ trách.

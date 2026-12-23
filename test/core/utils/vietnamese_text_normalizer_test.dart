import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/utils/vietnamese_text_normalizer.dart';

void main() {
  group('normalizeVietnamese', () {
    test('trả về chuỗi rỗng khi đầu vào rỗng hoặc chỉ có khoảng trắng', () {
      expect(normalizeVietnamese(''), '');
      expect(normalizeVietnamese('   \t\n  '), '');
    });

    test('bỏ dấu tiếng Việt và chuyển về chữ thường', () {
      expect(normalizeVietnamese('Cà phê sáng'), 'ca phe sang');
      expect(normalizeVietnamese('Ăn uống cuối tuần'), 'an uong cuoi tuan');
      expect(normalizeVietnamese('Hóa đơn tiền điện'), 'hoa don tien dien');
    });

    test('chuyển đổi đ và Đ thành d', () {
      expect(normalizeVietnamese('Đổ xăng đường Đồng Khởi'), 'do xang duong dong khoi');
      expect(normalizeVietnamese('ĐẶT ĐỒ ĂN'), 'dat do an');
    });

    test('giữ nguyên chuỗi không dấu và gom khoảng trắng thừa', () {
      expect(normalizeVietnamese('  tra   sua   tran  chau  '), 'tra sua tran chau');
      expect(normalizeVietnamese('ABC 123'), 'abc 123');
    });
  });
}

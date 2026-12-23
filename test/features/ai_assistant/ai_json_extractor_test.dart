import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/ai_assistant/data/ai_json_extractor.dart';

void main() {
  group('AiJsonExtractor', () {
    test('giải mã JSON object và array thuần hợp lệ', () {
      final obj = AiJsonExtractor.decodeObject(
        '{"transactions":[{"type":"expense","amount":45000}]}',
      );
      expect(obj, isNotNull);
      expect((obj!['transactions'] as List).length, 1);

      final list = AiJsonExtractor.decodeList('[1, "hai", {"a": true}]');
      expect(list, isNotNull);
      expect(list!.length, 3);
    });

    test('bóc tách JSON từ markdown code fence có văn bản bao quanh', () {
      const raw = '''
Đây là kết quả phân tích:
```json
{
  "headline": "Chi tiêu ổn định",
  "savingPotentialVnd": 300000
}
```
Hy vọng thông tin hữu ích.
''';

      final obj = AiJsonExtractor.decodeObject(raw);
      expect(obj, isNotNull);
      expect(obj!['headline'], 'Chi tiêu ổn định');
      expect(obj['savingPotentialVnd'], 300000);
    });

    test('xử lý ngoặc nhọn/vuông và dấu ngoặc kép escape bên trong chuỗi JSON', () {
      const raw = r'''
Kết quả [1]: {"note": "Mua {áo} [mới] \"giảm giá\"", "amount": 150000}
''';

      final obj = AiJsonExtractor.decodeObject(raw);
      expect(obj, isNotNull);
      expect(obj!['amount'], 150000);
      expect(obj['note'], r'Mua {áo} [mới] "giảm giá"');
    });

    test('trả về null an toàn khi rỗng hoặc JSON hỏng', () {
      expect(AiJsonExtractor.extractJsonString('   '), isNull);
      expect(AiJsonExtractor.decodeObject('không có json nào'), isNull);
      expect(AiJsonExtractor.decodeObject('{broken: true'), isNull);
      expect(AiJsonExtractor.decodeList('{"not":"a_list"}'), isNull);
    });
  });
}

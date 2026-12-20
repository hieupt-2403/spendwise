import 'dart:convert';

import 'package:drift/drift.dart';

/// Chuyển đổi `List<int>` (ví dụ `[80, 100]`) sang chuỗi JSON lưu trong SQLite.
class IntListJsonConverter extends TypeConverter<List<int>, String> {
  const IntListJsonConverter();

  @override
  List<int> fromSql(String fromDb) {
    final decoded = jsonDecode(fromDb);
    if (decoded is List) {
      return decoded.whereType<num>().map((e) => e.toInt()).toList();
    }
    return const [80, 100];
  }

  @override
  String toSql(List<int> value) => jsonEncode(value);
}

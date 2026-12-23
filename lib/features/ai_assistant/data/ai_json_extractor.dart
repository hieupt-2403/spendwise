import 'dart:convert';

/// Tiện ích bóc tách JSON object hoặc JSON array từ văn bản phản hồi AI.
///
/// Hỗ trợ phản hồi thô, markdown code fence (```` ```json ... ``` ````) hoặc văn bản
/// có giải thích xen kẽ, đảm bảo không ném ngoại lệ ra ngoài.
abstract final class AiJsonExtractor {
  static final RegExp _fencePattern = RegExp(
    r'```(?:json)?\s*([\s\S]*?)```',
    caseSensitive: false,
  );

  /// Trích xuất chuỗi JSON hợp lệ đầu tiên (Map hoặc List) từ [raw].
  static String? extractJsonString(String raw) {
    return _extractWithPredicate(raw, _isJsonContainer);
  }

  /// Giải mã phản hồi thành `Map<String, dynamic>`, trả về `null` nếu không hợp lệ.
  static Map<String, dynamic>? decodeObject(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final direct = _tryDecode(trimmed);
    if (direct is Map<String, dynamic>) {
      return direct;
    }
    if (direct is Map) {
      return Map<String, dynamic>.from(direct);
    }

    final extracted = _extractWithPredicate(trimmed, (d) => d is Map);
    if (extracted == null) return null;
    final decoded = _tryDecode(extracted);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return null;
  }

  /// Giải mã phản hồi thành `List<dynamic>`, trả về `null` nếu không hợp lệ.
  static List<dynamic>? decodeList(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final direct = _tryDecode(trimmed);
    if (direct is List<dynamic>) {
      return direct;
    }

    final extracted = _extractWithPredicate(trimmed, (d) => d is List);
    if (extracted == null) return null;
    final decoded = _tryDecode(extracted);
    if (decoded is List<dynamic>) {
      return decoded;
    }
    return null;
  }

  static String? _extractWithPredicate(
    String raw,
    bool Function(Object? decoded) predicate,
  ) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final direct = _tryDecode(trimmed);
    if (predicate(direct)) {
      return trimmed;
    }

    for (final match in _fencePattern.allMatches(trimmed)) {
      final inner = match.group(1)?.trim() ?? '';
      if (inner.isEmpty) continue;
      if (predicate(_tryDecode(inner))) {
        return inner;
      }
      final nested = _findBalancedJson(inner, predicate);
      if (nested != null) {
        return nested;
      }
    }

    return _findBalancedJson(trimmed, predicate);
  }

  static String? _findBalancedJson(
    String text,
    bool Function(Object? decoded) predicate,
  ) {
    for (var start = 0; start < text.length; start++) {
      final opener = text[start];
      if (opener != '{' && opener != '[') continue;

      final candidate = _scanBalancedFrom(text, start);
      if (candidate != null && predicate(_tryDecode(candidate))) {
        return candidate;
      }
    }
    return null;
  }

  static String? _scanBalancedFrom(String text, int start) {
    final stack = <String>[];
    var inString = false;
    var escaped = false;

    for (var i = start; i < text.length; i++) {
      final ch = text[i];

      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }

      if (ch == '"') {
        inString = true;
        continue;
      }

      if (ch == '{') {
        stack.add('}');
      } else if (ch == '[') {
        stack.add(']');
      } else if (ch == '}' || ch == ']') {
        if (stack.isEmpty || stack.last != ch) {
          return null;
        }
        stack.removeLast();
        if (stack.isEmpty) {
          return text.substring(start, i + 1);
        }
      }
    }
    return null;
  }

  static bool _isJsonContainer(Object? decoded) {
    return decoded is Map || decoded is List;
  }

  static Object? _tryDecode(String source) {
    try {
      return jsonDecode(source);
    } catch (_) {
      return null;
    }
  }
}

/// Bộ kiểm tra hợp lệ đầu vào cho các biểu mẫu xác thực và hồ sơ cá nhân.
abstract final class AuthValidators {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 72;
  static const int maxDisplayNameLength = 50;
  static const String defaultDisplayName = 'Người dùng SpendWise';

  static String? validateEmail(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Vui lòng nhập địa chỉ email.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Vui lòng nhập địa chỉ email hợp lệ.';
    }
    return null;
  }

  static String? validatePassword(String? raw) {
    final value = raw ?? '';
    if (value.isEmpty) {
      return 'Vui lòng nhập mật khẩu.';
    }
    if (value.length < minPasswordLength) {
      return 'Mật khẩu phải có ít nhất $minPasswordLength ký tự.';
    }
    if (value.length > maxPasswordLength) {
      return 'Mật khẩu không được vượt quá $maxPasswordLength ký tự.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? raw, String password) {
    final value = raw ?? '';
    if (value.isEmpty) {
      return 'Vui lòng nhập lại mật khẩu xác nhận.';
    }
    if (value != password) {
      return 'Mật khẩu xác nhận không khớp.';
    }
    return null;
  }

  static String? validateDisplayName(
    String? raw, {
    bool required = false,
  }) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Vui lòng nhập tên hiển thị.' : null;
    }
    if (trimmed.length > maxDisplayNameLength) {
      return 'Tên hiển thị tối đa $maxDisplayNameLength ký tự.';
    }
    return null;
  }

  /// Quy tắc fallback tên hiển thị:
  /// tên người dùng nhập / Google OAuth -> phần trước `@` của email -> "Người dùng SpendWise".
  static String resolveFallbackDisplayName({
    String? providedName,
    String? googleName,
    String? email,
  }) {
    final first = providedName?.trim();
    if (first != null && first.isNotEmpty) {
      return _clampName(first);
    }

    final second = googleName?.trim();
    if (second != null && second.isNotEmpty) {
      return _clampName(second);
    }

    final trimmedEmail = email?.trim();
    if (trimmedEmail != null && trimmedEmail.isNotEmpty) {
      final atIndex = trimmedEmail.indexOf('@');
      if (atIndex > 0) {
        final localPart = trimmedEmail.substring(0, atIndex).trim();
        if (localPart.isNotEmpty) {
          return _clampName(localPart);
        }
      }
    }

    return defaultDisplayName;
  }

  static String _clampName(String value) {
    if (value.length <= maxDisplayNameLength) return value;
    return value.substring(0, maxDisplayNameLength);
  }
}

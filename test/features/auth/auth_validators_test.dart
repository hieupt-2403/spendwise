import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/auth/domain/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    test('validateEmail chấp nhận email hợp lệ có khoảng trắng bao quanh và chặn email sai', () {
      expect(AuthValidators.validateEmail('  user@example.com '), isNull);
      expect(AuthValidators.validateEmail('user.name+1@vku.udn.vn'), isNull);

      expect(AuthValidators.validateEmail(''), isNotNull);
      expect(AuthValidators.validateEmail('   '), isNotNull);
      expect(AuthValidators.validateEmail('abc'), isNotNull);
      expect(AuthValidators.validateEmail('abc@'), isNotNull);
      expect(AuthValidators.validateEmail('abc@domain'), isNotNull);
      expect(AuthValidators.validateEmail('a b@domain.com'), isNotNull);
    });

    test('validatePassword kiểm tra khoảng 8..72 ký tự', () {
      expect(AuthValidators.validatePassword('12345678'), isNull);
      expect(AuthValidators.validatePassword('a' * 72), isNull);

      expect(AuthValidators.validatePassword(''), isNotNull);
      expect(AuthValidators.validatePassword('1234567'), isNotNull);
      expect(AuthValidators.validatePassword('a' * 73), isNotNull);
    });

    test('validateConfirmPassword kiểm tra khớp chính xác', () {
      expect(
        AuthValidators.validateConfirmPassword('Secret123', 'Secret123'),
        isNull,
      );
      expect(AuthValidators.validateConfirmPassword('', 'Secret123'), isNotNull);
      expect(
        AuthValidators.validateConfirmPassword('Secret124', 'Secret123'),
        isNotNull,
      );
    });

    test('validateDisplayName cho phép bỏ trống khi optional và giới hạn 1..50 ký tự', () {
      expect(AuthValidators.validateDisplayName(null), isNull);
      expect(AuthValidators.validateDisplayName('   '), isNull);
      expect(
        AuthValidators.validateDisplayName('   ', required: true),
        isNotNull,
      );
      expect(
        AuthValidators.validateDisplayName('a' * 50, required: true),
        isNull,
      );
      expect(
        AuthValidators.validateDisplayName('a' * 51, required: true),
        isNotNull,
      );
    });

    test('resolveFallbackDisplayName tuân thủ thứ tự ưu tiên và cắt tối đa 50 ký tự', () {
      expect(
        AuthValidators.resolveFallbackDisplayName(
          providedName: '  Nguyễn Dương ',
          googleName: 'Google User',
          email: 'duong@example.com',
        ),
        'Nguyễn Dương',
      );
      expect(
        AuthValidators.resolveFallbackDisplayName(
          providedName: '   ',
          googleName: 'Google User',
          email: 'duong@example.com',
        ),
        'Google User',
      );
      expect(
        AuthValidators.resolveFallbackDisplayName(
          providedName: null,
          googleName: '',
          email: 'minh.nguyen@spendwise.app',
        ),
        'minh.nguyen',
      );
      expect(
        AuthValidators.resolveFallbackDisplayName(
          providedName: null,
          googleName: null,
          email: '@invalid',
        ),
        AuthValidators.defaultDisplayName,
      );
      expect(
        AuthValidators.resolveFallbackDisplayName(
          providedName: 'A' * 65,
        ).length,
        50,
      );
    });
  });
}

import 'package:equatable/equatable.dart';

/// Trạng thái phiên toàn ứng dụng quyết định luồng điều hướng.
enum AuthStatus {
  initializing,
  unauthenticated,
  guest,
  authenticated,
}

/// Phương thức xác thực của tài khoản người dùng.
enum AuthProviderType {
  email,
  google;

  String get storageValue => name;

  String get displayLabel => switch (this) {
        AuthProviderType.email => 'Email & Mật khẩu',
        AuthProviderType.google => 'Google',
      };

  static AuthProviderType fromStorage(String? value) {
    return switch (value) {
      'google' => AuthProviderType.google,
      _ => AuthProviderType.email,
    };
  }
}

/// Snapshot bất biến của phiên làm việc hiện hành.
class AuthSession extends Equatable {
  const AuthSession({
    required this.status,
    this.userId,
    this.email,
    this.displayName,
    this.provider,
    this.isEmailVerified = false,
    this.isFromCache = false,
    this.isPasswordRecovery = false,
  })  : assert(
          status != AuthStatus.authenticated ||
              (userId != null && userId != ''),
          'Authenticated session must carry a non-empty userId.',
        ),
        assert(
          status != AuthStatus.guest || userId == null,
          'Guest session must have null userId.',
        );

  const AuthSession.initializing()
      : this(status: AuthStatus.initializing);

  const AuthSession.unauthenticated()
      : this(status: AuthStatus.unauthenticated);

  const AuthSession.guest()
      : this(status: AuthStatus.guest);

  const AuthSession.authenticated({
    required String userId,
    String? email,
    String? displayName,
    AuthProviderType provider = AuthProviderType.email,
    bool isEmailVerified = true,
    bool isFromCache = false,
    bool isPasswordRecovery = false,
  }) : this(
          status: AuthStatus.authenticated,
          userId: userId,
          email: email,
          displayName: displayName,
          provider: provider,
          isEmailVerified: isEmailVerified,
          isFromCache: isFromCache,
          isPasswordRecovery: isPasswordRecovery,
        );

  final AuthStatus status;
  final String? userId;
  final String? email;
  final String? displayName;
  final AuthProviderType? provider;
  final bool isEmailVerified;
  final bool isFromCache;
  final bool isPasswordRecovery;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isGuest => status == AuthStatus.guest;

  AuthSession copyWith({
    AuthStatus? status,
    String? userId,
    bool clearUserId = false,
    String? email,
    bool clearEmail = false,
    String? displayName,
    bool clearDisplayName = false,
    AuthProviderType? provider,
    bool clearProvider = false,
    bool? isEmailVerified,
    bool? isFromCache,
    bool? isPasswordRecovery,
  }) {
    return AuthSession(
      status: status ?? this.status,
      userId: clearUserId ? null : (userId ?? this.userId),
      email: clearEmail ? null : (email ?? this.email),
      displayName: clearDisplayName ? null : (displayName ?? this.displayName),
      provider: clearProvider ? null : (provider ?? this.provider),
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      isFromCache: isFromCache ?? this.isFromCache,
      isPasswordRecovery: isPasswordRecovery ?? this.isPasswordRecovery,
    );
  }

  Map<String, dynamic> toCacheJson() {
    return {
      'userId': userId,
      'email': email,
      'displayName': displayName,
      'provider': provider?.storageValue,
      'isEmailVerified': isEmailVerified,
    };
  }

  static AuthSession? fromCacheJson(Map<String, dynamic> json) {
    final userId = json['userId'] as String?;
    if (userId == null || userId.trim().isEmpty) {
      return null;
    }
    return AuthSession.authenticated(
      userId: userId,
      email: json['email'] as String?,
      displayName: json['displayName'] as String?,
      provider: AuthProviderType.fromStorage(json['provider'] as String?),
      isEmailVerified: json['isEmailVerified'] as bool? ?? true,
      isFromCache: true,
    );
  }

  @override
  List<Object?> get props => [
        status,
        userId,
        email,
        displayName,
        provider,
        isEmailVerified,
        isFromCache,
        isPasswordRecovery,
      ];
}

/// Kết quả đăng ký Email/Mật khẩu phân biệt nhánh chờ xác minh email và vào thẳng app.
class AuthSignUpOutcome extends Equatable {
  const AuthSignUpOutcome({
    required this.session,
    required this.requiresEmailVerification,
    required this.email,
  });

  final AuthSession? session;
  final bool requiresEmailVerification;
  final String email;

  @override
  List<Object?> get props => [session, requiresEmailVerification, email];
}

/// Mô hình hồ sơ cá nhân ánh xạ 1-1 với bảng `profiles`.
class UserProfileModel extends Equatable {
  const UserProfileModel({
    required this.id,
    this.displayName,
    this.currency = 'VND',
    this.locale = 'vi_VN',
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String? displayName;
  final String currency;
  final String locale;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  @override
  List<Object?> get props => [
        id,
        displayName,
        currency,
        locale,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

/// Lựa chọn xử lý thay đổi chưa đồng bộ khi người dùng bấm Đăng xuất.
enum SignOutChoice {
  syncAndSignOut,
  cancel,
  discardAndSignOut,
}

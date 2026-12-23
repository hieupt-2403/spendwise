import '../../../core/errors/app_exception.dart';
import '../../../core/errors/result.dart';
import 'auth_models.dart';

/// Giao diện xác thực tài khoản & quản lý phiên làm việc (tách rời đồng bộ).
abstract interface class AuthRepository {
  Future<AuthSession> loadInitialSession();
  Stream<AuthSession> watchSession();
  Stream<AppException> watchCallbackErrors();

  Future<Result<AuthSession>> enterGuestMode();

  Future<Result<AuthSession>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Result<AuthSignUpOutcome>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  Future<Result<void>> resendVerificationEmail(String email);
  Future<Result<void>> sendPasswordResetEmail(String email);
  Future<Result<void>> updatePassword(String newPassword);
  Future<Result<void>> startGoogleOAuth();

  /// Kết thúc phiên xác thực và dọn sạch dữ liệu cá nhân cục bộ (không phụ thuộc Sync).
  Future<Result<void>> signOut();
}

/// Giao diện quản lý hồ sơ cá nhân (`profiles`).
abstract interface class ProfileRepository {
  Stream<UserProfileModel?> watchProfile(String userId);

  Future<Result<UserProfileModel>> ensureProfile({
    required String userId,
    String? displayName,
    bool isExplicitUserInput = false,
  });

  Future<Result<UserProfileModel>> updateDisplayName({
    required String userId,
    required String displayName,
  });
}

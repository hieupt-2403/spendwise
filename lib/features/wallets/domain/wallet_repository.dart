import '../../../core/errors/result.dart';
import 'wallet_model.dart';

/// Contract công khai cho Quản lý Ví (tái sử dụng bởi `011`, `020`).
abstract interface class WalletRepository {
  /// Theo dõi danh sách ví đang hoạt động (chưa lưu trữ, chưa xóa mềm), sắp xếp theo `sortOrder`.
  Stream<List<WalletWithBalance>> watchActiveWallets();

  /// Theo dõi danh sách ví đã lưu trữ (chưa xóa mềm).
  Stream<List<WalletWithBalance>> watchArchivedWallets();

  /// Theo dõi toàn bộ ví (gồm cả ví đã lưu trữ, trừ xóa mềm) để tra cứu lịch sử giao dịch.
  Stream<List<WalletWithBalance>> watchAllWallets({bool includeArchived = true});

  /// Theo dõi chi tiết một ví kèm số dư và cờ `hasTransactions`.
  Stream<WalletWithBalance?> watchWalletById(String walletId);

  /// Tạo ví mới. Kiểm tra: tên 1–30 ký tự, không trùng ví active, số dư >= 0, tổng ví active < 20.
  Future<Result<WalletModel>> createWallet({
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  });

  /// Cập nhật ví. Nếu `hasTransactions == true` và `type` bị đổi -> `Result.failure(validation)`.
  Future<Result<WalletModel>> updateWallet({
    required String id,
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  });

  /// Lưu trữ (archive) ví: đặt `isArchived = true`, loại khỏi tổng tài sản.
  Future<Result<void>> archiveWallet(String id);

  /// Khôi phục ví: kiểm tra tổng ví active < 20 và không trùng tên với ví active.
  Future<Result<void>> restoreWallet(String id);

  /// Xóa mềm ví: CHỈ thành công khi ví chưa có bất kỳ giao dịch nào liên kết.
  Future<Result<void>> deleteWallet(String id);

  /// Cập nhật hàng loạt `sortOrder` theo thứ tự danh sách ID sau khi kéo thả.
  Future<Result<void>> reorderWallets(List<String> orderedWalletIds);
}

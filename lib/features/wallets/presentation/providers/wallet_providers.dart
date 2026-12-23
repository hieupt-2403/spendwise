import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/result.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/drift_wallet_repository.dart';
import '../../domain/wallet_balance_calculator.dart';
import '../../domain/wallet_model.dart';
import '../../domain/wallet_repository.dart';

/// Provider repository ví (dùng chung cho `010`, `011`, `020`).
final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DriftWalletRepository(
    db,
    currentUserIdGetter: () => ref.read(currentUserIdProvider),
  );
});

/// Danh sách ví đang hoạt động (chưa lưu trữ) kèm số dư hiện tại.
final walletsProvider = StreamProvider<List<WalletWithBalance>>((ref) {
  return ref.watch(walletRepositoryProvider).watchActiveWallets();
});

/// Danh sách ví đã lưu trữ.
final archivedWalletsProvider = StreamProvider<List<WalletWithBalance>>((ref) {
  return ref.watch(walletRepositoryProvider).watchArchivedWallets();
});

/// Map `id -> WalletWithBalance` gồm **cả ví đã lưu trữ** (dùng cho `011`/`020` tránh N+1 query).
final allWalletsMapProvider =
    Provider<AsyncValue<Map<String, WalletWithBalance>>>((ref) {
  final activeAsync = ref.watch(walletsProvider);
  final archivedAsync = ref.watch(archivedWalletsProvider);

  if (activeAsync.hasError) {
    return AsyncError(activeAsync.error!, activeAsync.stackTrace!);
  }
  if (archivedAsync.hasError) {
    return AsyncError(archivedAsync.error!, archivedAsync.stackTrace!);
  }
  if (!activeAsync.hasValue || !archivedAsync.hasValue) {
    return const AsyncLoading();
  }

  final map = <String, WalletWithBalance>{
    for (final item in activeAsync.value!) item.wallet.id: item,
    for (final item in archivedAsync.value!) item.wallet.id: item,
  };
  return AsyncData(map);
});

/// Chi tiết một ví kèm số dư và `hasTransactions`.
final walletByIdProvider =
    StreamProvider.family<WalletWithBalance?, String>((ref, walletId) {
  return ref.watch(walletRepositoryProvider).watchWalletById(walletId);
});

/// Số dư hiện tại (VND integer) của một ví (`walletId`).
final walletBalanceProvider =
    StreamProvider.family<int, String>((ref, walletId) {
  return ref
      .watch(walletRepositoryProvider)
      .watchWalletById(walletId)
      .map((item) => item?.currentBalance ?? 0);
});

/// Tổng tài sản — chỉ cộng các ví chưa lưu trữ.
final totalAssetsProvider = Provider<AsyncValue<int>>((ref) {
  return ref.watch(walletsProvider).whenData(calculateTotalAssets);
});

/// Controller thực thi các thao tác ghi cho Ví và luôn trả về [Result].
class WalletController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<Result<WalletModel>> createWallet({
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(walletRepositoryProvider).createWallet(
          name: name,
          type: type,
          initialBalance: initialBalance,
          colorHex: colorHex,
          iconKey: iconKey,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<WalletModel>> updateWallet({
    required String id,
    required String name,
    required WalletType type,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
  }) async {
    state = const AsyncLoading();
    final result = await ref.read(walletRepositoryProvider).updateWallet(
          id: id,
          name: name,
          type: type,
          initialBalance: initialBalance,
          colorHex: colorHex,
          iconKey: iconKey,
        );
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> archiveWallet(String id) async {
    state = const AsyncLoading();
    final result = await ref.read(walletRepositoryProvider).archiveWallet(id);
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> restoreWallet(String id) async {
    state = const AsyncLoading();
    final result = await ref.read(walletRepositoryProvider).restoreWallet(id);
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> deleteWallet(String id) async {
    state = const AsyncLoading();
    final result = await ref.read(walletRepositoryProvider).deleteWallet(id);
    state = const AsyncData(null);
    return result;
  }

  Future<Result<void>> reorderWallets(List<String> orderedWalletIds) async {
    final result = await ref
        .read(walletRepositoryProvider)
        .reorderWallets(orderedWalletIds);
    return result;
  }
}

final walletControllerProvider = AsyncNotifierProvider<WalletController, void>(
  WalletController.new,
);

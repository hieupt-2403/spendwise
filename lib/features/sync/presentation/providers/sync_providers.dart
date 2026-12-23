import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/platform/network_status_service.dart';
import '../../../../core/supabase/supabase_gateway.dart';
import '../../../auth/domain/auth_models.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/supabase_sync_repository.dart';
import '../../domain/sync_models.dart';
import '../../domain/sync_repository.dart';

/// Provider dịch vụ kiểm tra mạng (Android & Web).
final networkStatusServiceProvider = Provider<NetworkStatusService>((ref) {
  return ConnectivityNetworkStatusService();
});

/// Stream trạng thái trực tuyến hiện hành.
final isOnlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(networkStatusServiceProvider).watchIsOnline();
});

/// Provider điều phối đồng bộ hai chiều.
final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final gateway = ref.watch(supabaseGatewayProvider);
  final network = ref.watch(networkStatusServiceProvider);
  return SupabaseSyncRepository(
    db: db,
    gateway: gateway,
    networkStatus: network,
  );
});

/// Đếm số thay đổi cục bộ đang chờ đẩy lên đám mây; short-circuit ở Guest mode.
final pendingSyncCountProvider = StreamProvider<int>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value(0);
  }
  return ref.watch(syncRepositoryProvider).watchPendingCount(userId);
});

/// Controller điều phối auto-sync, Realtime, debounce và khóa mutex chống chạy chồng chéo.
/// Phụ thuộc 1 chiều vào [authSessionProvider] (`sync -> auth`).
class SyncController extends Notifier<SyncStateSnapshot> {
  static const Duration realtimeDebounce = Duration(milliseconds: 300);
  static const Duration autoPushDebounce = Duration(milliseconds: 800);

  RealtimeChannelHandle? _realtimeHandle;
  StreamSubscription<bool>? _onlineSub;
  StreamSubscription<int>? _pendingSub;
  Timer? _realtimeDebounceTimer;
  Timer? _autoPushDebounceTimer;

  String? _activeUserId;
  bool _disposed = false;
  bool _isSyncRunning = false;
  bool _hasQueuedSync = false;
  bool _queuedPullOnly = true;
  bool _lastKnownOnline = true;
  Completer<Result<void>>? _activeSyncCompleter;

  @override
  SyncStateSnapshot build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _teardown();
    });

    final authKey = ref.watch(
      authSessionProvider.select((s) => (status: s.status, userId: s.userId)),
    );

    if (authKey.status != AuthStatus.authenticated ||
        authKey.userId == null ||
        authKey.userId!.isEmpty) {
      _teardown();
      return const SyncStateSnapshot.idle();
    }

    final userId = authKey.userId!;
    final gateway = ref.read(supabaseGatewayProvider);
    if (!gateway.isAvailable) {
      _teardown();
      Future.microtask(() => _loadOfflineSummaryOnly(userId, unconfigured: true));
      return const SyncStateSnapshot(phase: SyncPhase.unconfigured);
    }

    Future.microtask(() => _startForUser(userId));
    return const SyncStateSnapshot.idle();
  }

  Future<void> _loadOfflineSummaryOnly(
    String userId, {
    required bool unconfigured,
  }) async {
    if (_disposed) return;
    final repo = ref.read(syncRepositoryProvider);
    final pending = await repo.getPendingCount(userId);
    final conflicts = await repo.getConflictCount(userId);
    final lastSyncedAt = await repo.getLastSyncedAt();
    if (_disposed) return;
    state = state.copyWith(
      phase: unconfigured ? SyncPhase.unconfigured : SyncPhase.idle,
      pendingCount: pending,
      conflictCount: conflicts,
      lastSyncedAt: lastSyncedAt,
      isRealtimeConnected: false,
    );
  }

  Future<void> _startForUser(String userId) async {
    if (_disposed) return;
    if (_activeUserId != userId) {
      _teardown();
    }
    _activeUserId = userId;

    final repo = ref.read(syncRepositoryProvider);
    final network = ref.read(networkStatusServiceProvider);
    final gateway = ref.read(supabaseGatewayProvider);

    final pending = await repo.getPendingCount(userId);
    final conflicts = await repo.getConflictCount(userId);
    final lastSyncedAt = await repo.getLastSyncedAt();
    final lastError = await repo.getLastSyncError();
    _lastKnownOnline = await network.isOnline();
    if (_disposed || _activeUserId != userId) return;

    state = SyncStateSnapshot(
      phase: !_lastKnownOnline
          ? SyncPhase.offline
          : (lastError != null
              ? SyncPhase.error
              : (lastSyncedAt != null ? SyncPhase.synced : SyncPhase.idle)),
      pendingCount: pending,
      conflictCount: conflicts,
      lastSyncedAt: lastSyncedAt,
      errorMessage: lastError,
      isRealtimeConnected: false,
    );

    _onlineSub ??= network.watchIsOnline().listen((online) {
      if (_disposed || _activeUserId != userId) return;
      final reconnected = !_lastKnownOnline && online;
      _lastKnownOnline = online;

      if (!online) {
        state = state.copyWith(
          phase: SyncPhase.offline,
          isRealtimeConnected: false,
        );
      } else if (reconnected) {
        _enqueueSync(userId: userId, pullOnly: false);
      }
    });

    _pendingSub ??= repo.watchPendingCount(userId).listen((count) {
      if (_disposed || _activeUserId != userId) return;
      state = state.copyWith(pendingCount: count);
      if (count > 0 && _lastKnownOnline && !_isSyncRunning) {
        _autoPushDebounceTimer?.cancel();
        _autoPushDebounceTimer = Timer(autoPushDebounce, () {
          if (_disposed || _activeUserId != userId) return;
          _enqueueSync(userId: userId, pullOnly: false);
        });
      }
    });

    _realtimeHandle ??= gateway.subscribeUserSyncChanges(
      userId: userId,
      onDatabaseChanged: () {
        if (_disposed || _activeUserId != userId) return;
        _realtimeDebounceTimer?.cancel();
        _realtimeDebounceTimer = Timer(realtimeDebounce, () {
          if (_disposed || _activeUserId != userId) return;
          _enqueueSync(userId: userId, pullOnly: true);
        });
      },
      onStatusChanged: (connected) {
        if (_disposed || _activeUserId != userId) return;
        state = state.copyWith(isRealtimeConnected: connected);
      },
    );

    // Kích hoạt chu trình đồng bộ đầu tiên ngay sau khi đăng nhập / khôi phục phiên.
    if (_lastKnownOnline) {
      await _enqueueSync(userId: userId, pullOnly: false);
    }
  }

  /// Kích hoạt đồng bộ thủ công từ nút "Đồng bộ ngay" trong Cài đặt.
  Future<Result<void>> syncNow() async {
    final session = ref.read(authSessionProvider);
    if (!session.isAuthenticated || session.userId == null) {
      return const Result.success(null);
    }
    final gateway = ref.read(supabaseGatewayProvider);
    if (!gateway.isAvailable) {
      const error = AppException(
        message:
            'Dịch vụ đám mây chưa được cấu hình. Dữ liệu vẫn được lưu an toàn trên thiết bị.',
        type: AppErrorType.network,
      );
      state = state.copyWith(
        phase: SyncPhase.unconfigured,
        errorMessage: error.message,
      );
      return const Result.failure(error);
    }
    return _enqueueSync(userId: session.userId!, pullOnly: false);
  }

  /// Kích hoạt đồng bộ khi ứng dụng quay lại tiền cảnh.
  void onAppResumed() {
    final userId = _activeUserId;
    if (_disposed || userId == null) return;
    final gateway = ref.read(supabaseGatewayProvider);
    if (!gateway.isAvailable) return;
    _enqueueSync(userId: userId, pullOnly: false);
  }

  Future<Result<void>> _enqueueSync({
    required String userId,
    required bool pullOnly,
  }) {
    if (_isSyncRunning) {
      _hasQueuedSync = true;
      _queuedPullOnly = _queuedPullOnly && pullOnly;
      return _activeSyncCompleter?.future ??
          Future.value(const Result.success(null));
    }

    final completer = Completer<Result<void>>();
    _activeSyncCompleter = completer;
    _runSyncLoop(
      userId: userId,
      initialPullOnly: pullOnly,
      completer: completer,
    );
    return completer.future;
  }

  Future<void> _runSyncLoop({
    required String userId,
    required bool initialPullOnly,
    required Completer<Result<void>> completer,
  }) async {
    _isSyncRunning = true;
    var currentPullOnly = initialPullOnly;
    Result<void> lastResult = const Result.success(null);

    try {
      while (true) {
        if (_disposed || _activeUserId != userId) {
          break;
        }

        state = state.copyWith(
          phase: SyncPhase.syncing,
          clearErrorMessage: true,
        );

        final repo = ref.read(syncRepositoryProvider);
        final batchResult = await repo.syncAll(
          userId: userId,
          pullOnly: currentPullOnly,
        );

        if (_disposed || _activeUserId != userId) {
          break;
        }

        final pending = await repo.getPendingCount(userId);
        final conflicts = await repo.getConflictCount(userId);
        final lastSyncedAt = await repo.getLastSyncedAt();
        if (_disposed || _activeUserId != userId) {
          break;
        }

        if (batchResult is Success<SyncBatchOutcome>) {
          lastResult = const Result.success(null);
          state = state.copyWith(
            phase: _lastKnownOnline ? SyncPhase.synced : SyncPhase.offline,
            pendingCount: pending,
            conflictCount: conflicts,
            lastSyncedAt: lastSyncedAt ?? batchResult.data.completedAt,
            clearErrorMessage: true,
          );
        } else if (batchResult is Failure<SyncBatchOutcome>) {
          lastResult = Result.failure(batchResult.error);
          final isOfflineError = !_lastKnownOnline ||
              batchResult.error.type == AppErrorType.network;
          state = state.copyWith(
            phase: isOfflineError ? SyncPhase.offline : SyncPhase.error,
            pendingCount: pending,
            conflictCount: conflicts,
            lastSyncedAt: lastSyncedAt,
            errorMessage: batchResult.error.message,
          );
        }

        if (!_hasQueuedSync) {
          break;
        }
        currentPullOnly = _queuedPullOnly;
        _hasQueuedSync = false;
        _queuedPullOnly = true;
      }
    } finally {
      _isSyncRunning = false;
      _hasQueuedSync = false;
      _queuedPullOnly = true;
      if (!completer.isCompleted) {
        completer.complete(lastResult);
      }
      if (identical(_activeSyncCompleter, completer)) {
        _activeSyncCompleter = null;
      }
    }
  }

  void _teardown() {
    _activeUserId = null;
    _hasQueuedSync = false;
    _queuedPullOnly = true;
    _realtimeDebounceTimer?.cancel();
    _realtimeDebounceTimer = null;
    _autoPushDebounceTimer?.cancel();
    _autoPushDebounceTimer = null;
    _onlineSub?.cancel();
    _onlineSub = null;
    _pendingSub?.cancel();
    _pendingSub = null;
    final handle = _realtimeHandle;
    _realtimeHandle = null;
    if (handle != null) {
      unawaited(handle.unsubscribe());
    }
  }
}

final syncControllerProvider =
    NotifierProvider<SyncController, SyncStateSnapshot>(
  SyncController.new,
);

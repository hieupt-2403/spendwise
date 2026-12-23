import 'package:equatable/equatable.dart';

/// Trạng thái đồng bộ hiển thị trong màn hình Cài đặt.
enum SyncPhase {
  idle,
  syncing,
  synced,
  offline,
  error,
  unconfigured,
}

/// Ảnh chụp trạng thái đồng bộ tổng hợp do `SyncController` phát hành.
class SyncStateSnapshot extends Equatable {
  const SyncStateSnapshot({
    required this.phase,
    this.pendingCount = 0,
    this.conflictCount = 0,
    this.lastSyncedAt,
    this.errorMessage,
    this.isRealtimeConnected = false,
  })  : assert(pendingCount >= 0, 'pendingCount must be >= 0'),
        assert(conflictCount >= 0, 'conflictCount must be >= 0');

  const SyncStateSnapshot.idle()
      : this(phase: SyncPhase.idle);

  final SyncPhase phase;
  final int pendingCount;
  final int conflictCount;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
  final bool isRealtimeConnected;

  SyncStateSnapshot copyWith({
    SyncPhase? phase,
    int? pendingCount,
    int? conflictCount,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? isRealtimeConnected,
  }) {
    return SyncStateSnapshot(
      phase: phase ?? this.phase,
      pendingCount: pendingCount ?? this.pendingCount,
      conflictCount: conflictCount ?? this.conflictCount,
      lastSyncedAt:
          clearLastSyncedAt ? null : (lastSyncedAt ?? this.lastSyncedAt),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      isRealtimeConnected: isRealtimeConnected ?? this.isRealtimeConnected,
    );
  }

  @override
  List<Object?> get props => [
        phase,
        pendingCount,
        conflictCount,
        lastSyncedAt,
        errorMessage,
        isRealtimeConnected,
      ];
}

/// Kết quả của một chu trình đồng bộ 2 chiều.
class SyncBatchOutcome extends Equatable {
  const SyncBatchOutcome({
    required this.pushedCount,
    required this.pulledCount,
    required this.conflictCount,
    required this.completedAt,
  });

  final int pushedCount;
  final int pulledCount;
  final int conflictCount;
  final DateTime completedAt;

  @override
  List<Object?> get props => [
        pushedCount,
        pulledCount,
        conflictCount,
        completedAt,
      ];
}

/// Kết quả giải quyết LWW giữa bản ghi local `pending` và bản ghi remote mới kéo về.
enum SyncConflictResolution {
  remoteWins,
  localWins,
  markedConflict,
}

/// Thống kê kết quả áp dụng các dòng kéo về từ Supabase cho 1 bảng.
class SyncPullStats extends Equatable {
  const SyncPullStats({
    required this.pulledCount,
    required this.appliedCount,
    required this.conflictCount,
    this.maxServerUpdatedAt,
  });

  const SyncPullStats.empty()
      : this(
          pulledCount: 0,
          appliedCount: 0,
          conflictCount: 0,
        );

  final int pulledCount;
  final int appliedCount;
  final int conflictCount;
  final DateTime? maxServerUpdatedAt;

  @override
  List<Object?> get props => [
        pulledCount,
        appliedCount,
        conflictCount,
        maxServerUpdatedAt,
      ];
}

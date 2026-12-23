import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Giao diện kiểm tra và theo dõi trạng thái kết nối mạng đa nền tảng (Android & Web).
abstract interface class NetworkStatusService {
  Future<bool> isOnline();
  Stream<bool> watchIsOnline();
}

/// Triển khai [NetworkStatusService] dựa trên `connectivity_plus`.
class ConnectivityNetworkStatusService implements NetworkStatusService {
  ConnectivityNetworkStatusService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((item) => item != ConnectivityResult.none);
  }

  @override
  Future<bool> isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _hasConnection(results);
    } catch (_) {
      // Fallback an toàn nếu môi trường test hoặc plugin chưa sẵn sàng.
      return true;
    }
  }

  @override
  Stream<bool> watchIsOnline() async* {
    yield await isOnline();
    try {
      yield* _connectivity.onConnectivityChanged
          .map(_hasConnection)
          .distinct();
    } catch (_) {
      // Giữ stream ổn định không ném exception ra UI khi thiếu platform channel.
    }
  }
}

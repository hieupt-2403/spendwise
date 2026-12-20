import 'package:flutter/foundation.dart';

/// Tiện ích nhận diện nền tảng an toàn để các tính năng phần cứng kiểm tra và fallback.
abstract final class PlatformUtils {
  /// `true` khi chạy trên Web (trình duyệt).
  static bool get isWeb => kIsWeb;

  /// `true` khi chạy trên thiết bị di động native (Android / iOS).
  static bool get isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// `true` khi chạy trên Android native.
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Cho biết thiết bị có hỗ trợ quét camera / sinh trắc học / thông báo nội bộ native hay không.
  static bool get supportsNativeHardware => isMobile;
}

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/config/app_config.dart';
import 'package:spendwise/core/platform/platform_services.dart';

void main() {
  group('AppConfig & PlatformServices (Safe Fallbacks)', () {
    test('AppConfig mặc định không crash khi thiếu --dart-define', () {
      expect(AppConfig.isConfigured, isFalse);
      expect(AppConfig.isSupabaseConfigured, isFalse);
      expect(AppConfig.isGeminiConfigured, isFalse);
    });

    test('CameraService fallback trả về Result.failure thân thiện', () async {
      final webCamera = WebCameraService();
      final result = await webCamera.pickReceiptImage();
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull?.message, contains('Không hỗ trợ camera'));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final provided = await container.read(cameraServiceProvider).pickReceiptImage();
      expect(provided.isFailure, isTrue);
    });

    test('BiometricService stub trả về isAvailable = false và không văng lỗi', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final biometric = container.read(biometricServiceProvider);

      expect(await biometric.isAvailable(), isFalse);
      final authResult = await biometric.authenticate();
      expect(authResult.isFailure, isTrue);
    });

    test('NotificationService stub bỏ qua im lặng với trạng thái không hỗ trợ', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notification = container.read(notificationServiceProvider);

      final scheduleRes = await notification.scheduleDaily();
      expect(scheduleRes.isSuccess, isTrue);
      expect(scheduleRes.dataOrNull?.label, 'không hỗ trợ');

      final cancelRes = await notification.cancelAll();
      expect(cancelRes.isSuccess, isTrue);
      expect(cancelRes.dataOrNull?.label, 'không hỗ trợ');
    });

    test('FileExportService fallback trả về chưa cài đặt', () async {
      final webExport = WebFileExportService();
      final webRes = await webExport.saveFile(Uint8List.fromList([1, 2, 3]), 'report.csv');
      expect(webRes.isFailure, isTrue);
      expect(webRes.errorOrNull?.message, contains('chưa cài đặt'));

      final stubExport = StubFileExportService();
      final stubRes = await stubExport.saveFile(Uint8List.fromList([1, 2, 3]), 'report.csv');
      expect(stubRes.isFailure, isTrue);
      expect(stubRes.errorOrNull?.message, contains('chưa cài đặt'));
    });
  });
}

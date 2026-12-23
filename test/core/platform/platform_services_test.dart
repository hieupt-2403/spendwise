import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:spendwise/core/config/app_config.dart';
import 'package:spendwise/core/platform/camera_service_impl.dart';
import 'package:spendwise/core/platform/camera_storage_web.dart' as web_storage;
import 'package:spendwise/core/platform/platform_services.dart';

class _DeniedImagePicker extends ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) {
    throw PlatformException(
      code: 'camera_access_denied',
      message: 'Permission denied',
    );
  }
}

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

    test('CameraServiceImpl trả lỗi thân thiện khi từ chối quyền camera', () async {
      final service = CameraServiceImpl(picker: _DeniedImagePicker());
      final result = await service.pickImage(source: ReceiptImageSource.camera);
      expect(result.isFailure, isTrue);
      expect(result.errorOrNull?.message, contains('chưa được cấp quyền'));
    });

    test('camera_storage_web từ chối ảnh vượt 1.5 MB và encode data URI hợp lệ', () async {
      final tooLarge = Uint8List(1600000);
      final failRes = await web_storage.saveReceiptImageBytes(
        tooLarge,
        fileName: 'big.jpg',
      );
      expect(failRes.isFailure, isTrue);
      expect(failRes.errorOrNull?.message, contains('1,5 MB'));

      final small = Uint8List.fromList([1, 2, 3, 4]);
      final okRes = await web_storage.saveReceiptImageBytes(
        small,
        fileName: 'receipt.jpg',
      );
      expect(okRes.isSuccess, isTrue);
      expect(okRes.dataOrNull, startsWith('data:image/jpeg;base64,'));
    });

    test('VoiceInputService stub trả về unsupported kèm hướng dẫn tiếng Việt an toàn',
        () async {
      const mobileVoice = StubVoiceInputService(isWebOverride: false);
      expect(await mobileVoice.isAvailable(), isFalse);
      final mobileOutcome = await mobileVoice.listenOnce();
      expect(mobileOutcome.status, VoiceListenStatus.unsupported);
      expect(mobileOutcome.isRecognized, isFalse);
      expect(mobileOutcome.message, contains('Gboard'));

      const webVoice = StubVoiceInputService(isWebOverride: true);
      final webOutcome = await webVoice.listenOnce();
      expect(webOutcome.status, VoiceListenStatus.unsupported);
      expect(webOutcome.message, contains('OS dictation'));

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final provided = container.read(voiceInputServiceProvider);
      expect(await provided.isAvailable(), isFalse);
    });
  });
}

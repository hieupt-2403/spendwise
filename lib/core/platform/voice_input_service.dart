import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Trạng thái kết quả một lượt nhận diện giọng nói.
enum VoiceListenStatus {
  recognized,
  cancelled,
  unsupported,
}

/// Kết quả trả về an toàn từ [VoiceInputService], không ném exception ra UI.
class VoiceListenOutcome extends Equatable {
  const VoiceListenOutcome._({
    required this.status,
    this.transcript,
    this.message,
  });

  const VoiceListenOutcome.recognized(String transcript)
      : this._(
          status: VoiceListenStatus.recognized,
          transcript: transcript,
        );

  const VoiceListenOutcome.cancelled({String? message})
      : this._(
          status: VoiceListenStatus.cancelled,
          message: message,
        );

  const VoiceListenOutcome.unsupported(String message)
      : this._(
          status: VoiceListenStatus.unsupported,
          message: message,
        );

  final VoiceListenStatus status;
  final String? transcript;
  final String? message;

  bool get isRecognized =>
      status == VoiceListenStatus.recognized &&
      transcript != null &&
      transcript!.trim().isNotEmpty;

  @override
  List<Object?> get props => [status, transcript, message];
}

/// Abstraction đa nền tảng cho nhập liệu bằng giọng nói (`003-ai-nlp-assistant`).
abstract interface class VoiceInputService {
  Future<bool> isAvailable();

  Future<VoiceListenOutcome> listenOnce({
    String localeId = 'vi_VN',
  });
}

/// Triển khai fallback an toàn cho Android & Web khi chưa bật SDK giọng nói native.
class StubVoiceInputService implements VoiceInputService {
  const StubVoiceInputService({this.isWebOverride});

  /// Cho phép test mô phỏng rõ luồng Web vs Mobile.
  final bool? isWebOverride;

  bool get _isWeb => isWebOverride ?? kIsWeb;

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<VoiceListenOutcome> listenOnce({
    String localeId = 'vi_VN',
  }) async {
    final guidance = _isWeb
        ? 'Trình duyệt hiện chưa bật nhập giọng nói trực tiếp. Bạn có thể dùng tính năng đọc chính tả của hệ điều hành (OS dictation) hoặc gõ trực tiếp vào ô nhập.'
        : 'Thiết bị chưa bật nhận diện giọng nói trực tiếp. Bạn hãy bấm biểu tượng micro trên bàn phím hệ thống (Gboard / bàn phím mặc định) để nhập nhanh bằng giọng nói.';

    return VoiceListenOutcome.unsupported(guidance);
  }
}

/// Provider dùng chung cho [VoiceInputService].
final voiceInputServiceProvider = Provider<VoiceInputService>((ref) {
  return const StubVoiceInputService();
});

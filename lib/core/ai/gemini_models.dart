import 'package:equatable/equatable.dart';

import '../errors/app_exception.dart';

/// Một phần nội dung gửi tới Gemini API (văn bản hoặc dữ liệu nhị phân inline).
sealed class GeminiPart extends Equatable {
  const GeminiPart();

  Map<String, dynamic> toJson();
}

/// Phần nội dung văn bản.
class GeminiTextPart extends GeminiPart {
  const GeminiTextPart(this.text);

  final String text;

  @override
  Map<String, dynamic> toJson() => {'text': text};

  @override
  List<Object?> get props => [text];
}

/// Phần dữ liệu inline Base64 (ảnh hóa đơn, chứng từ...).
class GeminiInlineDataPart extends GeminiPart {
  const GeminiInlineDataPart({
    required this.mimeType,
    required this.base64Data,
  });

  final String mimeType;
  final String base64Data;

  @override
  Map<String, dynamic> toJson() => {
        'inlineData': {
          'mimeType': mimeType,
          'data': base64Data,
        },
      };

  @override
  List<Object?> get props => [mimeType, base64Data];
}

/// Một lượt nội dung (`user` / `model` / `systemInstruction`).
class GeminiContent extends Equatable {
  const GeminiContent({
    this.role = 'user',
    required this.parts,
  });

  final String role;
  final List<GeminiPart> parts;

  Map<String, dynamic> toJson() => {
        'role': role,
        'parts': [for (final part in parts) part.toJson()],
      };

  Map<String, dynamic> toSystemInstructionJson() => {
        'parts': [for (final part in parts) part.toJson()],
      };

  @override
  List<Object?> get props => [role, parts];
}

/// Cấu hình sinh nội dung của Gemini API.
class GeminiGenerationConfig extends Equatable {
  const GeminiGenerationConfig({
    this.temperature,
    this.maxOutputTokens,
    this.responseMimeType,
    this.responseSchema,
  });

  final double? temperature;
  final int? maxOutputTokens;
  final String? responseMimeType;
  final Map<String, dynamic>? responseSchema;

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (temperature != null) {
      json['temperature'] = temperature;
    }
    if (maxOutputTokens != null) {
      json['maxOutputTokens'] = maxOutputTokens;
    }
    if (responseMimeType != null) {
      json['responseMimeType'] = responseMimeType;
    }
    if (responseSchema != null) {
      json['responseSchema'] = responseSchema;
    }
    return json;
  }

  @override
  List<Object?> get props => [
        temperature,
        maxOutputTokens,
        responseMimeType,
        responseSchema,
      ];
}

/// Payload yêu cầu gửi tới `models/{model}:generateContent`.
class GeminiGenerateRequest extends Equatable {
  const GeminiGenerateRequest({
    this.model,
    required this.contents,
    this.systemInstruction,
    this.generationConfig,
  });

  final String? model;
  final List<GeminiContent> contents;
  final GeminiContent? systemInstruction;
  final GeminiGenerationConfig? generationConfig;

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'contents': [for (final content in contents) content.toJson()],
    };
    if (systemInstruction != null) {
      json['systemInstruction'] = systemInstruction!.toSystemInstructionJson();
    }
    if (generationConfig != null) {
      final configJson = generationConfig!.toJson();
      if (configJson.isNotEmpty) {
        json['generationConfig'] = configJson;
      }
    }
    return json;
  }

  @override
  List<Object?> get props => [
        model,
        contents,
        systemInstruction,
        generationConfig,
      ];
}

/// Kết quả văn bản đã làm sạch từ phản hồi `generateContent`.
class GeminiGenerateResponse extends Equatable {
  const GeminiGenerateResponse({
    required this.text,
    this.finishReason,
    this.promptTokenCount,
    this.candidatesTokenCount,
  });

  final String text;
  final String? finishReason;
  final int? promptTokenCount;
  final int? candidatesTokenCount;

  /// Giải mã JSON phản hồi của Gemini API, bỏ qua thought parts và kiểm tra chặn an toàn.
  factory GeminiGenerateResponse.fromApiJson(Map<String, dynamic> json) {
    final promptFeedback = json['promptFeedback'];
    if (promptFeedback is Map) {
      final blockReason = promptFeedback['blockReason']?.toString().trim();
      if (blockReason != null && blockReason.isNotEmpty) {
        throw const AppException(
          message:
              'Nội dung bị hệ thống AI từ chối xử lý. Vui lòng thử lại với nội dung rõ ràng hơn.',
          type: AppErrorType.aiService,
        );
      }
    }

    final candidates = json['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const AppException(
        message: 'AI không trả về kết quả phân tích. Vui lòng thử lại.',
        type: AppErrorType.aiService,
      );
    }

    final firstCandidate = candidates.first;
    if (firstCandidate is! Map) {
      throw const AppException(
        message: 'Phản hồi từ AI không hợp lệ. Vui lòng thử lại.',
        type: AppErrorType.aiService,
      );
    }

    final finishReason = firstCandidate['finishReason']?.toString();
    if (_isBlockedFinishReason(finishReason)) {
      throw const AppException(
        message:
            'Nội dung không phù hợp với chính sách an toàn của AI. Vui lòng thử lại với nội dung khác.',
        type: AppErrorType.aiService,
      );
    }

    final content = firstCandidate['content'];
    final parts = content is Map ? content['parts'] : null;
    final buffer = StringBuffer();
    if (parts is List) {
      for (final part in parts) {
        if (part is Map && part['thought'] != true) {
          final partText = part['text'];
          if (partText is String) {
            buffer.write(partText);
          }
        }
      }
    }

    final extracted = buffer.toString().trim();
    if (extracted.isEmpty) {
      if (finishReason == 'MAX_TOKENS') {
        throw const AppException(
          message: 'Phản hồi AI bị cắt ngắn vượt giới hạn. Vui lòng thử lại.',
          type: AppErrorType.aiService,
        );
      }
      throw const AppException(
        message:
            'AI không trích xuất được nội dung từ dữ liệu đã gửi. Vui lòng thử lại.',
        type: AppErrorType.aiService,
      );
    }

    final usage = json['usageMetadata'];
    final promptTokens = usage is Map
        ? (usage['promptTokenCount'] as num?)?.toInt()
        : null;
    final candidatesTokens = usage is Map
        ? (usage['candidatesTokenCount'] as num?)?.toInt()
        : null;

    return GeminiGenerateResponse(
      text: extracted,
      finishReason: finishReason,
      promptTokenCount: promptTokens,
      candidatesTokenCount: candidatesTokens,
    );
  }

  static bool _isBlockedFinishReason(String? reason) {
    return switch (reason) {
      'SAFETY' ||
      'RECITATION' ||
      'BLOCKLIST' ||
      'PROHIBITED_CONTENT' ||
      'SPII' =>
        true,
      _ => false,
    };
  }

  @override
  List<Object?> get props => [
        text,
        finishReason,
        promptTokenCount,
        candidatesTokenCount,
      ];
}

import 'package:equatable/equatable.dart';

/// Mức độ đánh giá tổng thể tình hình chi tiêu.
enum InsightSeverity {
  positive('positive'),
  warning('warning'),
  critical('critical');

  const InsightSeverity(this.apiValue);

  final String apiValue;

  static InsightSeverity fromString(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'critical' => InsightSeverity.critical,
      'warning' => InsightSeverity.warning,
      _ => InsightSeverity.positive,
    };
  }
}

/// Nguồn tạo báo cáo phân tích thói quen chi tiêu.
enum InsightSource {
  gemini,
  localFallback,
}

/// Báo cáo phân tích thói quen chi tiêu có cấu trúc.
class SpendingInsightReport extends Equatable {
  const SpendingInsightReport({
    required this.headline,
    required this.highlights,
    required this.warnings,
    required this.recommendations,
    required this.savingPotentialVnd,
    required this.severity,
    required this.source,
    required this.generatedAt,
    this.noticeMessage,
  });

  final String headline;
  final List<String> highlights;
  final List<String> warnings;
  final List<String> recommendations;
  final int savingPotentialVnd;
  final InsightSeverity severity;
  final InsightSource source;
  final DateTime generatedAt;
  final String? noticeMessage;

  bool get isFallback => source == InsightSource.localFallback;

  SpendingInsightReport copyWith({
    String? headline,
    List<String>? highlights,
    List<String>? warnings,
    List<String>? recommendations,
    int? savingPotentialVnd,
    InsightSeverity? severity,
    InsightSource? source,
    DateTime? generatedAt,
    String? noticeMessage,
    bool clearNoticeMessage = false,
  }) {
    return SpendingInsightReport(
      headline: headline ?? this.headline,
      highlights: highlights ?? this.highlights,
      warnings: warnings ?? this.warnings,
      recommendations: recommendations ?? this.recommendations,
      savingPotentialVnd: savingPotentialVnd ?? this.savingPotentialVnd,
      severity: severity ?? this.severity,
      source: source ?? this.source,
      generatedAt: generatedAt ?? this.generatedAt,
      noticeMessage: clearNoticeMessage
          ? null
          : (noticeMessage ?? this.noticeMessage),
    );
  }

  @override
  List<Object?> get props => [
        headline,
        highlights,
        warnings,
        recommendations,
        savingPotentialVnd,
        severity,
        source,
        generatedAt,
        noticeMessage,
      ];
}

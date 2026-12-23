import '../../../core/ai/gemini_client.dart';
import '../../../core/ai/gemini_models.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/result.dart';
import '../../../core/platform/network_status_service.dart';
import '../../transactions/domain/transaction_model.dart';
import '../domain/ai_assistant_repository.dart';
import '../domain/financial_context_snapshot.dart';
import '../domain/local_financial_advisor.dart';
import '../domain/spending_insight_report.dart';
import 'ai_json_extractor.dart';

/// Service phân tích thói quen chi tiêu dùng Gemini JSON mode + fallback cục bộ.
class GeminiInsightService implements AiInsightService {
  GeminiInsightService({
    required this._geminiClient,
    required this._networkStatus,
    this._advisor = const LocalFinancialAdvisor(),
    this._nowGetter,
  });

  static const String _offlineNotice =
      'Đang ngoại tuyến — hiển thị phân tích định lượng trực tiếp từ dữ liệu trên thiết bị.';
  static const String _noKeyNotice =
      'Chưa cấu hình Gemini AI — hiển thị phân tích định lượng từ dữ liệu trên thiết bị.';
  static const String _aiErrorNotice =
      'Không thể nhận báo cáo sâu từ Gemini lúc này — đã hiển thị phân tích cục bộ.';

  static const Map<String, dynamic> _responseSchema = {
    'type': 'OBJECT',
    'properties': {
      'headline': {'type': 'STRING'},
      'highlights': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'warnings': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'recommendations': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'savingPotentialVnd': {'type': 'INTEGER'},
      'severity': {
        'type': 'STRING',
        'enum': ['positive', 'warning', 'critical'],
      },
    },
    'required': [
      'headline',
      'highlights',
      'warnings',
      'recommendations',
      'savingPotentialVnd',
      'severity',
    ],
  };

  final GeminiClient _geminiClient;
  final NetworkStatusService _networkStatus;
  final LocalFinancialAdvisor _advisor;
  final DateTime Function()? _nowGetter;

  @override
  Future<Result<SpendingInsightReport>> generateInsights({
    required FinancialContextSnapshot snapshot,
  }) async {
    final now = _nowGetter?.call() ?? DateTime.now();

    if (!_geminiClient.isConfigured) {
      return Result.success(
        _advisor.buildLocalInsights(
          snapshot,
          noticeMessage: _noKeyNotice,
          now: now,
        ),
      );
    }

    final online = await _networkStatus.isOnline();
    if (!online) {
      return Result.success(
        _advisor.buildLocalInsights(
          snapshot,
          noticeMessage: _offlineNotice,
          now: now,
        ),
      );
    }

    final systemInstruction = GeminiContent(
      role: 'system',
      parts: [
        GeminiTextPart(_buildSystemInstruction(snapshot)),
      ],
    );

    final aiResult = await _geminiClient.generateJson(
      systemInstruction: systemInstruction,
      contents: const [
        GeminiContent(
          role: 'user',
          parts: [
            GeminiTextPart(
              'Hãy phân tích thói quen chi tiêu tháng hiện tại, chỉ ra điểm nổi bật, cảnh báo và khuyến nghị tiết kiệm thực tế bằng JSON.',
            ),
          ],
        ),
      ],
      responseSchema: _responseSchema,
      temperature: 0.2,
      maxOutputTokens: 1536,
    );

    if (aiResult is Failure<GeminiGenerateResponse>) {
      return Result.success(
        _advisor.buildLocalInsights(
          snapshot,
          noticeMessage: _safeNotice(aiResult.error),
          now: now,
        ),
      );
    }

    final decoded = AiJsonExtractor.decodeObject(
      aiResult.dataOrNull?.text ?? '',
    );
    final report = _parseReport(decoded, now);
    if (report == null) {
      return Result.success(
        _advisor.buildLocalInsights(
          snapshot,
          noticeMessage: _aiErrorNotice,
          now: now,
        ),
      );
    }

    return Result.success(report);
  }

  SpendingInsightReport? _parseReport(
    Map<String, dynamic>? json,
    DateTime now,
  ) {
    if (json == null) return null;

    final headline = json['headline']?.toString().trim() ?? '';
    if (headline.isEmpty) return null;

    final highlights = _parseStringList(json['highlights']);
    final warnings = _parseStringList(json['warnings']);
    final recommendations = _parseStringList(json['recommendations']);

    if (highlights.isEmpty && warnings.isEmpty && recommendations.isEmpty) {
      return null;
    }

    final rawSaving = json['savingPotentialVnd'];
    var savingPotential = 0;
    if (rawSaving is num) {
      savingPotential = rawSaving.round();
    } else if (rawSaving is String) {
      savingPotential =
          double.tryParse(rawSaving.replaceAll(RegExp(r'[^0-9.-]'), ''))
              ?.round() ??
          0;
    }
    savingPotential = savingPotential.clamp(0, TransactionConstraints.maxAmount);

    final severity = InsightSeverity.fromString(json['severity']?.toString());

    return SpendingInsightReport(
      headline: headline,
      highlights: highlights,
      warnings: warnings,
      recommendations: recommendations,
      savingPotentialVnd: savingPotential,
      severity: severity,
      source: InsightSource.gemini,
      generatedAt: now,
    );
  }

  List<String> _parseStringList(Object? raw) {
    if (raw is! List) return const [];
    final items = <String>[];
    for (final entry in raw) {
      final text = entry?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        items.add(text);
      }
    }
    return items;
  }

  String _safeNotice(AppException error) {
    if (error.type == AppErrorType.network) {
      return _offlineNotice;
    }
    if (error.type == AppErrorType.unauthorized) {
      return _noKeyNotice;
    }
    return _aiErrorNotice;
  }

  String _buildSystemInstruction(FinancialContextSnapshot snapshot) {
    return '''
Bạn là chuyên gia phân tích tài chính cá nhân SpendWise.
Dựa strictly vào NGỮ CẢNH TÀI CHÍNH CÁ NHÂN dưới đây để trả về JSON đánh giá:
- headline: 1 câu kết luận ngắn gọn tiếng Việt.
- highlights: 2–4 điểm nổi bật định lượng từ số liệu thật.
- warnings: các cảnh báo rủi ro (ngân sách >= 80%, vượt hạn mức, ví âm, chi > thu); mảng rỗng nếu không có cảnh báo.
- recommendations: 2–4 gợi ý hành động cụ thể, khả thi theo dữ liệu người dùng.
- savingPotentialVnd: số tiền VND ước tính có thể tiết kiệm/tháng (số nguyên >= 0).
- severity: "positive" | "warning" | "critical".

${snapshot.toPromptText()}
'''.trim();
  }
}

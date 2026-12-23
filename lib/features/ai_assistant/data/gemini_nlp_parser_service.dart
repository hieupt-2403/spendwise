import '../../../core/ai/gemini_client.dart';
import '../../../core/ai/gemini_models.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/result.dart';
import '../../../core/platform/network_status_service.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../../core/utils/vietnamese_text_normalizer.dart';
import '../../categories/domain/category_model.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../wallets/domain/wallet_model.dart';
import '../domain/ai_assistant_repository.dart';
import '../domain/nlp_transaction_draft.dart';
import '../domain/vietnamese_nlp_fallback_parser.dart';
import 'ai_json_extractor.dart';

/// Service tách giao dịch tiếng Việt dùng Gemini JSON mode + tự động fallback cục bộ.
class GeminiNlpParserService implements AiNlpParserService {
  GeminiNlpParserService({
    required this._geminiClient,
    required this._networkStatus,
    this._fallbackParser = const VietnameseNlpFallbackParser(),
  });

  final GeminiClient _geminiClient;
  final NetworkStatusService _networkStatus;
  final VietnameseNlpFallbackParser _fallbackParser;

  static const String _offlineNotice =
      'Đang ngoại tuyến — đã phân tích nhanh bằng bộ xử lý tiếng Việt trên thiết bị.';
  static const String _noKeyNotice =
      'Chưa cấu hình Gemini AI — đã phân tích nhanh bằng bộ xử lý tiếng Việt trên thiết bị.';
  static const String _aiErrorNotice =
      'Trợ lý Gemini tạm bận hoặc chưa phản hồi đúng định dạng — đã tự động chuyển sang bộ xử lý trên thiết bị.';

  static const Map<String, dynamic> _responseSchema = {
    'type': 'OBJECT',
    'properties': {
      'transactions': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'type': {
              'type': 'STRING',
              'enum': ['expense', 'income', 'transfer'],
            },
            'amount': {'type': 'INTEGER'},
            'walletId': {'type': 'STRING'},
            'toWalletId': {'type': 'STRING'},
            'categoryId': {'type': 'STRING'},
            'occurredDate': {'type': 'STRING'},
            'note': {'type': 'STRING'},
            'confidence': {'type': 'STRING'},
          },
          'required': ['type', 'amount', 'note'],
        },
      },
    },
    'required': ['transactions'],
  };

  @override
  Future<Result<NlpParseResult>> parseTransactions({
    required String rawText,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    String? defaultWalletId,
    String? defaultSecondaryWalletId,
    TransactionSource source = TransactionSource.nlp,
    DateTime? referenceNow,
  }) async {
    final now = referenceNow ?? DateTime.now();
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return Result.success(
        _fallbackParser.parse(
          rawText: trimmed,
          wallets: wallets,
          categories: categories,
          defaultWalletId: defaultWalletId,
          defaultSecondaryWalletId: defaultSecondaryWalletId,
          source: source,
          referenceNow: now,
        ),
      );
    }

    if (!_geminiClient.isConfigured) {
      return Result.success(
        _fallbackParser.parse(
          rawText: trimmed,
          wallets: wallets,
          categories: categories,
          defaultWalletId: defaultWalletId,
          defaultSecondaryWalletId: defaultSecondaryWalletId,
          source: source,
          referenceNow: now,
          noticeMessage: _noKeyNotice,
        ),
      );
    }

    final online = await _networkStatus.isOnline();
    if (!online) {
      return Result.success(
        _fallbackParser.parse(
          rawText: trimmed,
          wallets: wallets,
          categories: categories,
          defaultWalletId: defaultWalletId,
          defaultSecondaryWalletId: defaultSecondaryWalletId,
          source: source,
          referenceNow: now,
          noticeMessage: _offlineNotice,
        ),
      );
    }

    final activeWallets =
        wallets.where((w) => !w.isArchived && w.deletedAt == null).toList();
    final activeCategories =
        categories.where((c) => !c.isArchived && c.deletedAt == null).toList();

    final systemPrompt = _buildSystemInstruction(
      activeWallets: activeWallets,
      activeCategories: activeCategories,
      defaultWalletId: defaultWalletId,
      referenceNow: now,
    );

    final aiResult = await _geminiClient.generateJson(
      systemInstruction: GeminiContent(
        role: 'system',
        parts: [GeminiTextPart(systemPrompt)],
      ),
      contents: [
        GeminiContent(
          role: 'user',
          parts: [GeminiTextPart(trimmed)],
        ),
      ],
      responseSchema: _responseSchema,
      temperature: 0.1,
      maxOutputTokens: 1536,
    );

    if (aiResult is Failure<GeminiGenerateResponse>) {
      return Result.success(
        _fallbackParser.parse(
          rawText: trimmed,
          wallets: wallets,
          categories: categories,
          defaultWalletId: defaultWalletId,
          defaultSecondaryWalletId: defaultSecondaryWalletId,
          source: source,
          referenceNow: now,
          noticeMessage: _safeNoticeForFailure(aiResult.error),
        ),
      );
    }

    final responseText = aiResult.dataOrNull?.text ?? '';
    final decoded = AiJsonExtractor.decodeObject(responseText);
    final rawItems = decoded?['transactions'];
    if (rawItems is! List) {
      return Result.success(
        _fallbackParser.parse(
          rawText: trimmed,
          wallets: wallets,
          categories: categories,
          defaultWalletId: defaultWalletId,
          defaultSecondaryWalletId: defaultSecondaryWalletId,
          source: source,
          referenceNow: now,
          noticeMessage: _aiErrorNotice,
        ),
      );
    }

    final drafts = <NlpTransactionDraft>[];
    for (final item in rawItems) {
      if (item is! Map) continue;
      final draft = _sanitizeDraft(
        raw: Map<String, dynamic>.from(item),
        activeWallets: activeWallets,
        activeCategories: activeCategories,
        defaultWalletId: defaultWalletId,
        defaultSecondaryWalletId: defaultSecondaryWalletId,
        source: source,
        now: now,
      );
      if (draft != null) {
        drafts.add(draft);
      }
    }

    if (drafts.isEmpty) {
      final fallbackResult = _fallbackParser.parse(
        rawText: trimmed,
        wallets: wallets,
        categories: categories,
        defaultWalletId: defaultWalletId,
        defaultSecondaryWalletId: defaultSecondaryWalletId,
        source: source,
        referenceNow: now,
      );
      if (fallbackResult.drafts.isNotEmpty) {
        return Result.success(
          NlpParseResult(
            drafts: fallbackResult.drafts,
            parseSource: NlpParseSource.localFallback,
            noticeMessage: _aiErrorNotice,
          ),
        );
      }
      return const Result.success(
        NlpParseResult(
          drafts: [],
          parseSource: NlpParseSource.gemini,
          noticeMessage: VietnameseNlpFallbackParser.noDraftFoundMessage,
        ),
      );
    }

    return Result.success(
      NlpParseResult(
        drafts: drafts,
        parseSource: NlpParseSource.gemini,
      ),
    );
  }

  NlpTransactionDraft? _sanitizeDraft({
    required Map<String, dynamic> raw,
    required List<WalletModel> activeWallets,
    required List<CategoryModel> activeCategories,
    required String? defaultWalletId,
    required String? defaultSecondaryWalletId,
    required TransactionSource source,
    required DateTime now,
  }) {
    final parsedAmount = _parseAmount(raw['amount']);
    if (parsedAmount == null || parsedAmount <= 0) {
      return null;
    }
    final clampedAmount = parsedAmount.clamp(
      TransactionConstraints.minAmount,
      TransactionConstraints.maxAmount,
    );

    final type = TransactionType.fromDbValue(
      raw['type']?.toString().trim().toLowerCase() ?? 'expense',
    );

    final occurredAt = _parseAndClampDate(
      raw['occurredDate']?.toString(),
      now,
    );

    WalletModel? sourceWallet = _resolveWallet(
      raw['walletId']?.toString(),
      activeWallets,
    );
    WalletModel? targetWallet;

    if (type == TransactionType.transfer) {
      targetWallet = _resolveWallet(
        raw['toWalletId']?.toString(),
        activeWallets,
        excludeId: sourceWallet?.id,
      );
      sourceWallet ??= _findWalletById(activeWallets, defaultWalletId) ??
          (activeWallets.isNotEmpty ? activeWallets.first : null);
      if (targetWallet == null && activeWallets.length >= 2) {
        final fallbackSecond =
            _findWalletById(activeWallets, defaultSecondaryWalletId);
        if (fallbackSecond != null && fallbackSecond.id != sourceWallet?.id) {
          targetWallet = fallbackSecond;
        } else {
          for (final w in activeWallets) {
            if (w.id != sourceWallet?.id) {
              targetWallet = w;
              break;
            }
          }
        }
      }
      if (targetWallet != null && targetWallet.id == sourceWallet?.id) {
        targetWallet = null;
      }
    } else {
      sourceWallet ??= _findWalletById(activeWallets, defaultWalletId) ??
          (activeWallets.isNotEmpty ? activeWallets.first : null);
    }

    CategoryModel? matchedCategory;
    String? categoryId;
    if (type != TransactionType.transfer) {
      matchedCategory = _resolveCategory(
        raw['categoryId']?.toString(),
        type,
        activeCategories,
      );
      categoryId = matchedCategory?.id ??
          (type == TransactionType.income
              ? kDefaultOtherIncomeCategoryId
              : kDefaultOtherExpenseCategoryId);
    }

    var note = (raw['note']?.toString() ?? '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (note.isEmpty) {
      note = type == TransactionType.transfer
          ? 'Chuyển khoản nội bộ'
          : (matchedCategory?.name ?? 'Giao dịch AI');
    }
    if (note.length > TransactionConstraints.maxNoteLength) {
      note = note.substring(0, TransactionConstraints.maxNoteLength).trim();
    }

    final confidenceRaw = raw['confidence']?.toString().trim();
    final confidenceLabel = (confidenceRaw != null && confidenceRaw.isNotEmpty)
        ? confidenceRaw
        : 'Gemini AI';

    return NlpTransactionDraft(
      localId: UuidGenerator.v4(),
      type: type,
      amount: clampedAmount,
      walletId: sourceWallet?.id,
      toWalletId: targetWallet?.id,
      categoryId: categoryId,
      occurredAt: occurredAt,
      note: note,
      source: source,
      isSelected: true,
      confidenceLabel: confidenceLabel,
      matchedCategoryName: matchedCategory?.name ??
          (type == TransactionType.transfer ? null : 'Khác'),
      matchedWalletName: sourceWallet?.name,
      matchedToWalletName: targetWallet?.name,
    );
  }

  int? _parseAmount(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) {
      final cleaned = raw.trim().replaceAll(RegExp(r'[^0-9.-]'), '');
      if (cleaned.isEmpty) return null;
      final asDouble = double.tryParse(cleaned);
      return asDouble?.round();
    }
    return null;
  }

  DateTime _parseAndClampDate(String? raw, DateTime now) {
    if (raw == null || raw.trim().isEmpty) return now;
    final trimmed = raw.trim();

    final dateOnlyMatch =
        RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(trimmed);
    if (dateOnlyMatch != null) {
      final year = int.tryParse(dateOnlyMatch.group(1)!);
      final month = int.tryParse(dateOnlyMatch.group(2)!);
      final day = int.tryParse(dateOnlyMatch.group(3)!);
      if (year != null && month != null && day != null) {
        final candidate = DateTime(
          year,
          month,
          day,
          now.hour,
          now.minute,
          now.second,
        );
        if (candidate.year == year &&
            candidate.month == month &&
            candidate.day == day) {
          return candidate.isAfter(now) ? now : candidate;
        }
      }
      return now;
    }

    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return now;
    final local = parsed.isUtc ? parsed.toLocal() : parsed;
    return local.isAfter(now) ? now : local;
  }

  WalletModel? _resolveWallet(
    String? candidate,
    List<WalletModel> activeWallets, {
    String? excludeId,
  }) {
    if (candidate == null || candidate.trim().isEmpty) return null;
    final trimmed = candidate.trim();
    for (final w in activeWallets) {
      if (w.id == trimmed && w.id != excludeId) return w;
    }
    final normCandidate = normalizeVietnamese(trimmed);
    for (final w in activeWallets) {
      if (w.id != excludeId && normalizeVietnamese(w.name) == normCandidate) {
        return w;
      }
    }
    return null;
  }

  WalletModel? _findWalletById(List<WalletModel> activeWallets, String? id) {
    if (id == null || id.isEmpty) return null;
    for (final w in activeWallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  CategoryModel? _resolveCategory(
    String? candidate,
    TransactionType type,
    List<CategoryModel> activeCategories,
  ) {
    final matching = activeCategories
        .where((c) => c.type.dbValue == type.dbValue)
        .toList();
    if (matching.isEmpty) return null;

    if (candidate != null && candidate.trim().isNotEmpty) {
      final trimmed = candidate.trim();
      for (final c in matching) {
        if (c.id == trimmed) return c;
      }
      final normCandidate = normalizeVietnamese(trimmed);
      for (final c in matching) {
        if (normalizeVietnamese(c.name) == normCandidate) return c;
      }
    }

    final defaultOtherId = type == TransactionType.income
        ? kDefaultOtherIncomeCategoryId
        : kDefaultOtherExpenseCategoryId;
    for (final c in matching) {
      if (c.id == defaultOtherId) return c;
    }
    for (final c in matching) {
      if (normalizeVietnamese(c.name) == 'khac') return c;
    }
    return matching.first;
  }

  String _safeNoticeForFailure(AppException error) {
    if (error.type == AppErrorType.network) {
      return _offlineNotice;
    }
    if (error.type == AppErrorType.unauthorized) {
      return _noKeyNotice;
    }
    return _aiErrorNotice;
  }

  String _buildSystemInstruction({
    required List<WalletModel> activeWallets,
    required List<CategoryModel> activeCategories,
    required String? defaultWalletId,
    required DateTime referenceNow,
  }) {
    final local = referenceNow.toLocal();
    final todayIso =
        '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';

    final buffer = StringBuffer();
    buffer.writeln(
      'Bạn là bộ tách giao dịch tài chính cá nhân tiếng Việt cho ứng dụng SpendWise.',
    );
    buffer.writeln('Ngày hiện tại (local): $todayIso.');
    buffer.writeln(
      'Nhiệm vụ: Bóc tách câu nhập tự nhiên thành danh sách JSON `transactions`. Mỗi khoản gồm:',
    );
    buffer.writeln(
      '- type: "expense" (chi), "income" (thu), hoặc "transfer" (chuyển giữa 2 ví).',
    );
    buffer.writeln(
      '- amount: số nguyên VND (hiểu k=1000, tr/triệu/củ=1000000, xị=100000).',
    );
    buffer.writeln(
      '- walletId / toWalletId: chọn chính xác id trong danh sách ví dưới đây (transfer cần walletId khác toWalletId).',
    );
    buffer.writeln(
      '- categoryId: chọn chính xác id danh mục cùng loại (rỗng hoặc bỏ qua nếu là transfer).',
    );
    buffer.writeln(
      '- occurredDate: định dạng YYYY-MM-DD (không vượt quá $todayIso).',
    );
    buffer.writeln('- note: mô tả ngắn gọn tiếng Việt <= 200 ký tự.');

    if (defaultWalletId != null && defaultWalletId.isNotEmpty) {
      buffer.writeln('- Ví mặc định nếu câu không nêu tên ví: $defaultWalletId.');
    }

    buffer.writeln('Danh sách ví khả dụng:');
    for (final w in activeWallets) {
      buffer.writeln('- id=${w.id} | name=${w.name} | type=${w.type.dbValue}');
    }

    buffer.writeln('Danh sách danh mục khả dụng:');
    for (final c in activeCategories) {
      buffer.writeln('- id=${c.id} | name=${c.name} | type=${c.type.dbValue}');
    }

    return buffer.toString().trim();
  }
}

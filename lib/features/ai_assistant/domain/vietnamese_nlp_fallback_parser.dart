import '../../../core/utils/uuid_generator.dart';
import '../../../core/utils/vietnamese_text_normalizer.dart';
import '../../categories/domain/category_model.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../wallets/domain/wallet_model.dart';
import 'nlp_transaction_draft.dart';

/// Bộ phân tích giao dịch tiếng Việt thuần Dart chạy offline (0 độ trễ, không cần API key).
class VietnameseNlpFallbackParser {
  const VietnameseNlpFallbackParser();

  static const String emptyInputMessage =
      'Vui lòng nhập mô tả giao dịch kèm số tiền (ví dụ: "Sáng ăn phở 45k, đổ xăng 80k").';
  static const String noDraftFoundMessage =
      'Chưa nhận diện được khoản thu/chi có số tiền hợp lệ. Thử ví dụ: "Ăn sáng 45k, đổ xăng 80k" hoặc "Nhận lương 12tr vào Techcombank".';

  static final RegExp _lineOrSemicolonRegExp = RegExp(r'[\r\n;]+');
  static final RegExp _commaNotDigitRegExp = RegExp(r'(?<!\d),(?!\d)');
  static final RegExp _conjunctionRegExp = RegExp(
    r'\s+(?:và|va|rồi|roi|xong|sau đó|sau do)\s+',
    caseSensitive: false,
  );

  static final RegExp _dateFullRegExp = RegExp(
    r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})\b',
  );
  static final RegExp _dateShortRegExp = RegExp(
    r'\b(\d{1,2})[/-](\d{1,2})\b',
  );
  static final RegExp _timeColonOrHRegExp = RegExp(
    r'\b\d{1,2}[:h]\d{1,2}\b',
  );
  static final RegExp _timeHourOnlyRegExp = RegExp(r'\b\d{1,2}h\b');
  static final RegExp _yearPhraseRegExp = RegExp(r'\bnam\s+\d{4}\b');

  // Số tiền ghép: 1tr2, 1tr25, 1tr200, 2 củ 5, 1 triệu 500k
  static final RegExp _compoundWithUnitRegExp = RegExp(
    r'(?<![a-z0-9.,])(\d+)\s*(tr|trieu|cu)\s*(\d{1,3})\s*(k|nghin|ngan)(?![a-z0-9])',
  );
  static final RegExp _compoundNoUnitRegExp = RegExp(
    r'(?<![a-z0-9.,])(\d+)\s*(tr|trieu|cu)\s*(\d{1,3})(?![a-z0-9.,])(?!\s*(?:nguoi|cai|chiec|lan|ngay|thang|nam|vi|ly|coc|bat|to|phan|suat|hop|goi|chai|ve)\b)',
  );

  // Số tiền có đơn vị chuẩn
  static final RegExp _unitAmountRegExp = RegExp(
    r'(?<![a-z0-9.,])(\d+(?:[.,]\d+)*)\s*(ty|tr|trieu|cu|xi|k|nghin|ngan|vnd|dong|d)(?![a-z0-9])',
  );

  // Số trần có phân tách hàng nghìn (250.000) hoặc >= 4 chữ số (250000)
  static final RegExp _bareGroupedAmountRegExp = RegExp(
    r'(?<![a-z0-9.,])(\d{1,3}(?:[.,]\d{3})+)(?![a-z0-9.,])',
  );
  static final RegExp _barePlainAmountRegExp = RegExp(
    r'(?<![a-z0-9.,])(\d{4,15})(?![a-z0-9.,])',
  );

  static const Map<String, String> _asciiDiacriticMap = {
    'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
    'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
    'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
    'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
    'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
    'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
    'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
    'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
    'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
    'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
    'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
    'đ': 'd',
  };

  /// Thứ tự ưu tiên kiểm tra từ khóa danh mục Chi (nhóm đặc thù trước nhóm "mua").
  static const List<({String categoryName, List<String> keywords})>
      _expenseCategoryRules = [
    (
      categoryName: 'suc khoe',
      keywords: [
        'thuoc',
        'tiem thuoc',
        'nha thuoc',
        'long chau',
        'pharmacity',
        'kham benh',
        'benh vien',
        'phong kham',
        'nha khoa',
        'tram y te',
        'xet nghiem',
        'bao hiem y te',
        'tap gym',
        'gym',
        'yoga',
        'vitamin',
        'bac si',
      ],
    ),
    (
      categoryName: 'giao duc',
      keywords: [
        'hoc phi',
        'sach',
        'sach vo',
        'tai lieu',
        'khoa hoc',
        'hoc tieng anh',
        'ielts',
        'toeic',
        'udemy',
        'coursera',
        'van phong pham',
        'luyen thi',
        'hoc them',
      ],
    ),
    (
      categoryName: 'giai tri',
      keywords: [
        'xem phim',
        'rap phim',
        've phim',
        'cgv',
        'lotte cinema',
        'galaxy',
        'nap game',
        'game',
        'netflix',
        'spotify',
        'youtube',
        'karaoke',
        'du lich',
        'khach san',
        'homestay',
        'concert',
        'bowling',
        'bida',
      ],
    ),
    (
      categoryName: 'hoa don',
      keywords: [
        'tien dien',
        'tien nuoc',
        'tien mang',
        'internet',
        'wifi',
        'cuoc dien thoai',
        'nap card',
        'the cao',
        'tien nha',
        'thue nha',
        'tien tro',
        'phong tro',
        'phi dich vu',
        'chung cu',
        'tien gas',
        'binh gas',
        'hoa don',
        'truyen hinh',
        '4g',
        '5g',
      ],
    ),
    (
      categoryName: 'di chuyen',
      keywords: [
        'do xang',
        'xang',
        'dau xe',
        'grabcar',
        'grabbike',
        'grab',
        'xanh sm',
        'gojek',
        'taxi',
        'xe om',
        'xe buyt',
        've xe',
        've tau',
        've may bay',
        'gui xe',
        'giu xe',
        'rua xe',
        'sua xe',
        'thay nhot',
        'cau duong',
        'cao toc',
      ],
    ),
    (
      categoryName: 'an uong',
      keywords: [
        'an sang',
        'an trua',
        'an toi',
        'an vat',
        'an dem',
        'do an',
        'thuc an',
        'quan an',
        'nha hang',
        'pho',
        'bun bo',
        'bun rieu',
        'bun cha',
        'bun',
        'com tam',
        'com ga',
        'com',
        'chao',
        'hu tieu',
        'banh mi',
        'banh cuon',
        'tra sua',
        'ca phe',
        'cafe',
        'coffee',
        'highlands',
        'phuc long',
        'starbucks',
        'nuoc ngot',
        'tra chanh',
        'sinh to',
        'bia',
        'nhau',
        'lau',
        'nuong',
        'buffet',
        'pizza',
        'ga ran',
        'kfc',
        'lotteria',
        'di cho',
        'trai cay',
      ],
    ),
    (
      categoryName: 'mua sam',
      keywords: [
        'mua sam',
        'shopping',
        'shopee',
        'lazada',
        'tiki',
        'tiktok shop',
        'sieu thi',
        'bach hoa',
        'winmart',
        'coopmart',
        'quan ao',
        'ao thun',
        'ao khoac',
        'giay dep',
        'giay',
        'my pham',
        'nuoc hoa',
        'do gia dung',
        'dien thoai',
        'tai nghe',
        'phu kien',
        'dong ho',
        'mua',
      ],
    ),
  ];

  static const List<({String categoryName, List<String> keywords})>
      _incomeCategoryRules = [
    (
      categoryName: 'luong',
      keywords: ['luong', 'nhan luong', 'tien luong', 'luong cung', 'tam ung'],
    ),
    (
      categoryName: 'thuong',
      keywords: [
        'thuong',
        'hoa hong',
        'bonus',
        'kpi',
        'li xi',
        'trung thuong',
        'tien thuong',
      ],
    ),
  ];

  static const List<String> _incomePhrases = [
    'nhan chuyen khoan',
    'nhan tien',
    'nhan luong',
    'nhan thuong',
    'nhan loc',
    'duoc chuyen',
    'duoc tang',
    'duoc cho',
    'duoc tra',
    'duoc hoan',
    'duoc li xi',
    'hoan tien',
    'cashback',
    'bo me cho',
    'me cho',
    'ba cho',
    'anh cho',
    'chi cho',
    'tang tien',
    'luong',
    'thuong',
    'thu nhap',
    'lai suat',
    'co tuc',
    'ban hang',
    'ban do',
    'thu tien',
    'tien ve',
    'kiem duoc',
    'freelance',
    'hoc bong',
    'tro cap',
    'li xi',
    'thu no',
    'doi no',
  ];

  static const Map<String, List<String>> _walletAliases = {
    'techcombank': ['techcombank', 'tcb'],
    'vietcombank': ['vietcombank', 'vcb'],
    'vietinbank': ['vietinbank', 'vtb'],
    'mbbank': ['mbbank', 'mb bank', 'mb'],
    'tpbank': ['tpbank', 'tpb'],
    'vpbank': ['vpbank', 'vpb'],
    'bidv': ['bidv'],
    'acb': ['acb'],
    'momo': ['momo'],
    'zalopay': ['zalopay', 'zalo pay'],
    'shopeepay': ['shopeepay', 'shopee pay'],
    'vnpay': ['vnpay', 'vn pay'],
    'tien mat': ['tien mat', 'tm', 'cash'],
  };

  /// Tách [rawText] tiếng Việt thành 0..n bản nháp giao dịch.
  NlpParseResult parse({
    required String rawText,
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
    String? defaultWalletId,
    String? defaultSecondaryWalletId,
    TransactionSource source = TransactionSource.nlp,
    DateTime? referenceNow,
    String? noticeMessage,
  }) {
    final now = referenceNow ?? DateTime.now();
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return NlpParseResult(
        drafts: const [],
        parseSource: NlpParseSource.localFallback,
        noticeMessage: noticeMessage ?? emptyInputMessage,
      );
    }

    final activeWallets =
        wallets.where((w) => !w.isArchived && w.deletedAt == null).toList();
    final activeCategories =
        categories.where((c) => !c.isArchived && c.deletedAt == null).toList();

    final clauses = _splitIntoClauses(trimmed);
    if (clauses.isEmpty) {
      return NlpParseResult(
        drafts: const [],
        parseSource: NlpParseSource.localFallback,
        noticeMessage: noticeMessage ?? noDraftFoundMessage,
      );
    }

    DateTime? inheritedDate;
    final drafts = <NlpTransactionDraft>[];

    for (var i = 0; i < clauses.length; i++) {
      final clause = clauses[i];
      final amounts = _extractAmountMatches(clause);
      if (amounts.isEmpty) continue;

      final parsedDate = _extractDate(clause, now);
      if (i == 0 && parsedDate != null && _startsWithDateCue(clause)) {
        inheritedDate = parsedDate;
      }
      final occurredAt = _clampToNow(parsedDate ?? inheritedDate ?? now, now);

      final amount = amounts.first.amount
          .clamp(TransactionConstraints.minAmount, TransactionConstraints.maxAmount);
      final type = _detectType(clause, activeWallets);

      String? walletId;
      String? toWalletId;
      String? matchedWalletName;
      String? matchedToWalletName;

      if (type == TransactionType.transfer) {
        final resolved = _resolveTransferWallets(
          clause: clause,
          activeWallets: activeWallets,
          defaultWalletId: defaultWalletId,
          defaultSecondaryWalletId: defaultSecondaryWalletId,
        );
        walletId = resolved.source?.id;
        toWalletId = resolved.target?.id;
        matchedWalletName = resolved.source?.name;
        matchedToWalletName = resolved.target?.name;
      } else {
        final resolved = _resolveSingleWallet(
          clause: clause,
          activeWallets: activeWallets,
          defaultWalletId: defaultWalletId,
        );
        walletId = resolved?.id;
        matchedWalletName = resolved?.name;
      }

      CategoryModel? matchedCategory;
      String? categoryId;
      if (type != TransactionType.transfer) {
        matchedCategory = _resolveCategory(
          clause: clause,
          type: type,
          activeCategories: activeCategories,
        );
        categoryId = matchedCategory?.id ??
            (type == TransactionType.income
                ? kDefaultOtherIncomeCategoryId
                : kDefaultOtherExpenseCategoryId);
      }

      final note = _cleanNote(
        clause,
        fallbackLabel: type == TransactionType.transfer
            ? 'Chuyển khoản nội bộ'
            : (matchedCategory?.name ?? 'Giao dịch AI'),
      );

      drafts.add(
        NlpTransactionDraft(
          localId: UuidGenerator.v4(),
          type: type,
          amount: amount,
          walletId: walletId,
          toWalletId: toWalletId,
          categoryId: categoryId,
          occurredAt: occurredAt,
          note: note,
          source: source,
          isSelected: true,
          confidenceLabel: 'Phân tích cục bộ',
          matchedCategoryName: matchedCategory?.name ??
              (type == TransactionType.transfer ? null : 'Khác'),
          matchedWalletName: matchedWalletName,
          matchedToWalletName: matchedToWalletName,
        ),
      );
    }

    if (drafts.isEmpty) {
      return NlpParseResult(
        drafts: const [],
        parseSource: NlpParseSource.localFallback,
        noticeMessage: noticeMessage ?? noDraftFoundMessage,
      );
    }

    return NlpParseResult(
      drafts: drafts,
      parseSource: NlpParseSource.localFallback,
      noticeMessage: noticeMessage,
    );
  }

  List<String> _splitIntoClauses(String rawText) {
    final primaryParts = <String>[];
    for (final line in rawText.split(_lineOrSemicolonRegExp)) {
      for (final commaPart in line.split(_commaNotDigitRegExp)) {
        for (final conjPart in commaPart.split(_conjunctionRegExp)) {
          final cleaned = conjPart.trim();
          if (cleaned.isNotEmpty) {
            primaryParts.add(cleaned);
          }
        }
      }
    }

    final merged = <String>[];
    final pendingBuffer = <String>[];

    for (final part in primaryParts) {
      if (_extractAmountMatches(part).isEmpty) {
        pendingBuffer.add(part);
        continue;
      }

      if (pendingBuffer.isNotEmpty) {
        merged.add('${pendingBuffer.join(', ')}, $part');
        pendingBuffer.clear();
      } else {
        merged.add(part);
      }
    }

    if (pendingBuffer.isNotEmpty && merged.isNotEmpty) {
      merged[merged.length - 1] =
          '${merged.last}, ${pendingBuffer.join(', ')}';
      pendingBuffer.clear();
    }

    final finalClauses = <String>[];
    for (final chunk in merged) {
      final split = _splitMultiAmountChunk(chunk);
      finalClauses.addAll(split);
    }
    return finalClauses;
  }

  List<String> _splitMultiAmountChunk(String chunk) {
    final unitAmounts = _extractAmountMatches(chunk)
        .where((m) => m.hasExplicitUnit)
        .toList();
    if (unitAmounts.length <= 1) {
      return [chunk];
    }

    final ascii = _toAsciiLowerKeepLength(chunk);
    if (ascii == null) {
      return [chunk];
    }

    final result = <String>[];
    var startIndex = 0;
    for (var i = 0; i < unitAmounts.length - 1; i++) {
      final splitAt = unitAmounts[i].endIndex;
      if (splitAt > startIndex && splitAt <= chunk.length) {
        final piece = chunk.substring(startIndex, splitAt).trim();
        if (piece.isNotEmpty) {
          result.add(piece);
        }
        startIndex = splitAt;
      }
    }
    final tail = chunk.substring(startIndex).trim();
    if (tail.isNotEmpty) {
      result.add(tail);
    }
    return result.isEmpty ? [chunk] : result;
  }

  List<_AmountMatch> _extractAmountMatches(String text) {
    final sameLength = _toAsciiLowerKeepLength(text);
    final target = sameLength ?? normalizeVietnamese(text);
    final masked = _maskDatesAndTimes(target);
    final occupied = List<bool>.filled(masked.length, false);
    final matches = <_AmountMatch>[];

    bool isOccupied(int start, int end) {
      for (var i = start; i < end; i++) {
        if (occupied[i]) return true;
      }
      return false;
    }

    void markOccupied(int start, int end) {
      for (var i = start; i < end; i++) {
        occupied[i] = true;
      }
    }

    // 1. Cụm ghép có đơn vị phụ (1 triệu 500k)
    for (final m in _compoundWithUnitRegExp.allMatches(masked)) {
      if (isOccupied(m.start, m.end)) continue;
      final major = int.tryParse(m.group(1)!) ?? 0;
      final minor = int.tryParse(m.group(3)!) ?? 0;
      final minorUnit = m.group(4)!;
      final minorFactor = (minorUnit == 'k' ||
              minorUnit == 'nghin' ||
              minorUnit == 'ngan')
          ? 1000
          : 1;
      final value = major * 1000000 + minor * minorFactor;
      if (value > 0) {
        markOccupied(m.start, m.end);
        matches.add(
          _AmountMatch(
            amount: value,
            startIndex: m.start,
            endIndex: m.end,
            hasExplicitUnit: true,
          ),
        );
      }
    }

    // 2. Cụm ghép rút gọn (1tr2, 1tr25, 1tr200, 2 củ 5)
    for (final m in _compoundNoUnitRegExp.allMatches(masked)) {
      if (isOccupied(m.start, m.end)) continue;
      final major = int.tryParse(m.group(1)!) ?? 0;
      final minorRaw = m.group(3)!;
      final minorInt = int.tryParse(minorRaw) ?? 0;
      final minorValue = switch (minorRaw.length) {
        1 => minorInt * 100000,
        2 => minorInt * 10000,
        _ => minorInt * 1000,
      };
      final value = major * 1000000 + minorValue;
      if (value > 0) {
        markOccupied(m.start, m.end);
        matches.add(
          _AmountMatch(
            amount: value,
            startIndex: m.start,
            endIndex: m.end,
            hasExplicitUnit: true,
          ),
        );
      }
    }

    // 3. Số tiền kèm đơn vị đơn lẻ
    for (final m in _unitAmountRegExp.allMatches(masked)) {
      if (isOccupied(m.start, m.end)) continue;
      final numRaw = m.group(1)!;
      final unit = m.group(2)!;
      final value = _computeUnitAmount(numRaw, unit);
      if (value != null && value > 0) {
        markOccupied(m.start, m.end);
        matches.add(
          _AmountMatch(
            amount: value,
            startIndex: m.start,
            endIndex: m.end,
            hasExplicitUnit: true,
          ),
        );
      }
    }

    // 4. Số trần không đơn vị (250.000 hoặc 250000)
    if (matches.isEmpty) {
      for (final m in _bareGroupedAmountRegExp.allMatches(masked)) {
        if (isOccupied(m.start, m.end)) continue;
        final digits = m.group(1)!.replaceAll(RegExp(r'[.,]'), '');
        final value = _safeParseBigIntClamped(digits);
        if (value != null && value > 0) {
          markOccupied(m.start, m.end);
          matches.add(
            _AmountMatch(
              amount: value,
              startIndex: m.start,
              endIndex: m.end,
              hasExplicitUnit: false,
            ),
          );
        }
      }
    }

    if (matches.isEmpty) {
      for (final m in _barePlainAmountRegExp.allMatches(masked)) {
        if (isOccupied(m.start, m.end)) continue;
        final value = _safeParseBigIntClamped(m.group(1)!);
        if (value != null && value >= 1000) {
          markOccupied(m.start, m.end);
          matches.add(
            _AmountMatch(
              amount: value,
              startIndex: m.start,
              endIndex: m.end,
              hasExplicitUnit: false,
            ),
          );
        }
      }
    }

    matches.sort((a, b) => a.startIndex.compareTo(b.startIndex));
    return matches;
  }

  int? _computeUnitAmount(String rawNumber, String unit) {
    final multiplier = switch (unit) {
      'ty' => 1000000000,
      'tr' || 'trieu' || 'cu' => 1000000,
      'xi' => 100000,
      'k' || 'nghin' || 'ngan' => 1000,
      'd' || 'dong' || 'vnd' => 1,
      _ => 0,
    };
    if (multiplier == 0) return null;

    if (multiplier == 1) {
      final digits = rawNumber.replaceAll(RegExp(r'[.,]'), '');
      return _safeParseBigIntClamped(digits);
    }

    // Dạng phân tách hàng nghìn (vd: 1.200k -> 1200 * 1000 = 1.200.000)
    if (RegExp(r'^\d{1,3}(?:[.,]\d{3})+$').hasMatch(rawNumber)) {
      final digits = rawNumber.replaceAll(RegExp(r'[.,]'), '');
      final base = BigInt.tryParse(digits);
      if (base == null) return null;
      return _clampBigInt(base * BigInt.from(multiplier));
    }

    // Dạng thập phân (vd: 1.5tr, 45,5k)
    if (RegExp(r'^\d+[.,]\d{1,2}$').hasMatch(rawNumber)) {
      final parsed = double.tryParse(rawNumber.replaceAll(',', '.'));
      if (parsed == null || parsed <= 0) return null;
      final rounded = (parsed * multiplier).round();
      return rounded.clamp(
        TransactionConstraints.minAmount,
        TransactionConstraints.maxAmount,
      );
    }

    final digits = rawNumber.replaceAll(RegExp(r'[.,]'), '');
    final base = BigInt.tryParse(digits);
    if (base == null || base <= BigInt.zero) return null;
    return _clampBigInt(base * BigInt.from(multiplier));
  }

  int? _safeParseBigIntClamped(String digits) {
    final parsed = BigInt.tryParse(digits);
    if (parsed == null || parsed <= BigInt.zero) return null;
    return _clampBigInt(parsed);
  }

  int _clampBigInt(BigInt value) {
    final minB = BigInt.from(TransactionConstraints.minAmount);
    final maxB = BigInt.from(TransactionConstraints.maxAmount);
    if (value < minB) return TransactionConstraints.minAmount;
    if (value > maxB) return TransactionConstraints.maxAmount;
    return value.toInt();
  }

  String _maskDatesAndTimes(String text) {
    var out = text;
    for (final pattern in [
      _dateFullRegExp,
      _dateShortRegExp,
      _timeColonOrHRegExp,
      _timeHourOnlyRegExp,
      _yearPhraseRegExp,
    ]) {
      out = out.replaceAllMapped(pattern, (m) => ' ' * (m.end - m.start));
    }
    return out;
  }

  bool _startsWithDateCue(String clause) {
    final norm = normalizeVietnamese(clause);
    const prefixes = [
      'hom nay',
      'hom qua',
      'hom kia',
      'ngay mai',
      'sang nay',
      'trua nay',
      'chieu nay',
      'toi nay',
      'ngay ',
    ];
    for (final prefix in prefixes) {
      if (norm.startsWith(prefix)) return true;
    }
    return RegExp(r'^\d{1,2}[/-]\d{1,2}').hasMatch(norm);
  }

  DateTime? _extractDate(String clause, DateTime now) {
    final norm = normalizeVietnamese(clause);

    if (_containsPhrase(norm, 'hom kia')) {
      return _shiftDayKeepingTime(now, -2);
    }
    if (_containsPhrase(norm, 'hom qua')) {
      return _shiftDayKeepingTime(now, -1);
    }
    if (_containsPhrase(norm, 'ngay mai')) {
      return _shiftDayKeepingTime(now, 1);
    }
    if (_containsPhrase(norm, 'hom nay') ||
        _containsPhrase(norm, 'sang nay') ||
        _containsPhrase(norm, 'trua nay') ||
        _containsPhrase(norm, 'chieu nay') ||
        _containsPhrase(norm, 'toi nay')) {
      return now;
    }

    final fullMatch = _dateFullRegExp.firstMatch(norm);
    if (fullMatch != null) {
      final day = int.tryParse(fullMatch.group(1)!);
      final month = int.tryParse(fullMatch.group(2)!);
      final rawYear = int.tryParse(fullMatch.group(3)!);
      if (day != null && month != null && rawYear != null) {
        final year = rawYear < 100 ? 2000 + rawYear : rawYear;
        final built = _buildValidatedDate(year, month, day, now);
        if (built != null) return built;
      }
    }

    final shortMatch = _dateShortRegExp.firstMatch(norm);
    if (shortMatch != null) {
      final day = int.tryParse(shortMatch.group(1)!);
      final month = int.tryParse(shortMatch.group(2)!);
      if (day != null && month != null) {
        final built = _buildValidatedDate(now.year, month, day, now);
        if (built != null) return built;
      }
    }

    return null;
  }

  DateTime _shiftDayKeepingTime(DateTime now, int deltaDays) {
    final target = DateTime(now.year, now.month, now.day + deltaDays);
    return DateTime(
      target.year,
      target.month,
      target.day,
      now.hour,
      now.minute,
      now.second,
    );
  }

  DateTime? _buildValidatedDate(int year, int month, int day, DateTime now) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final candidate = DateTime(year, month, day, now.hour, now.minute, now.second);
    if (candidate.year != year ||
        candidate.month != month ||
        candidate.day != day) {
      return null;
    }
    return candidate;
  }

  DateTime _clampToNow(DateTime candidate, DateTime now) {
    return candidate.isAfter(now) ? now : candidate;
  }

  TransactionType _detectType(String clause, List<WalletModel> activeWallets) {
    final norm = normalizeVietnamese(clause);

    // Kiểm tra nhận chuyển khoản / nhận tiền trước để không nhầm thành transfer.
    for (final phrase in _incomePhrases) {
      if (_containsPhrase(norm, phrase)) {
        return TransactionType.income;
      }
    }

    if (_containsPhrase(norm, 'chuyen khoan') ||
        _containsPhrase(norm, 'rut tien')) {
      return TransactionType.transfer;
    }

    final hasDirectionalTransfer = RegExp(
      r'\btu\b.+\b(?:sang|qua|vao|toi|den)\b',
    ).hasMatch(norm);
    final hasWalletMention = _findAllWalletMentions(norm, activeWallets).isNotEmpty;

    if (_containsPhrase(norm, 'chuyen tien')) {
      final looksLikeBill = _containsPhrase(norm, 'tien nha') ||
          _containsPhrase(norm, 'tien tro') ||
          _containsPhrase(norm, 'tien dien') ||
          _containsPhrase(norm, 'tien nuoc');
      if (hasDirectionalTransfer || hasWalletMention || !looksLikeBill) {
        return TransactionType.transfer;
      }
    }

    if ((_containsPhrase(norm, 'chuyen') || _containsPhrase(norm, 'nap tien')) &&
        hasDirectionalTransfer &&
        hasWalletMention) {
      return TransactionType.transfer;
    }

    if (hasDirectionalTransfer &&
        _findAllWalletMentions(norm, activeWallets).length >= 2) {
      return TransactionType.transfer;
    }

    return TransactionType.expense;
  }

  ({WalletModel? source, WalletModel? target}) _resolveTransferWallets({
    required String clause,
    required List<WalletModel> activeWallets,
    String? defaultWalletId,
    String? defaultSecondaryWalletId,
  }) {
    if (activeWallets.isEmpty) {
      return (source: null, target: null);
    }

    final norm = normalizeVietnamese(clause);
    WalletModel? source;
    WalletModel? target;

    final dirMatch = RegExp(
      r'\btu\s+(.+?)\s+(?:sang|qua|vao|toi|den)\s+(.+)$',
    ).firstMatch(norm);
    if (dirMatch != null) {
      final left = dirMatch.group(1)!;
      final right = dirMatch.group(2)!;
      source = _findFirstWalletMention(left, activeWallets);
      target = _findFirstWalletMention(
        right,
        activeWallets,
        excludeId: source?.id,
      );
    }

    if (source == null || target == null) {
      final mentions = _findAllWalletMentions(norm, activeWallets);
      if (source == null && mentions.isNotEmpty) {
        source = mentions.first;
      }
      if (target == null) {
        for (final w in mentions) {
          if (w.id != source?.id) {
            target = w;
            break;
          }
        }
      }
    }

    source ??= _findActiveWalletById(activeWallets, defaultWalletId) ??
        activeWallets.first;

    if (target == null && activeWallets.length >= 2) {
      final secondaryDefault =
          _findActiveWalletById(activeWallets, defaultSecondaryWalletId);
      if (secondaryDefault != null && secondaryDefault.id != source.id) {
        target = secondaryDefault;
      } else {
        for (final w in activeWallets) {
          if (w.id != source.id) {
            target = w;
            break;
          }
        }
      }
    }

    if (target != null && target.id == source.id) {
      target = null;
    }

    return (source: source, target: target);
  }

  WalletModel? _resolveSingleWallet({
    required String clause,
    required List<WalletModel> activeWallets,
    String? defaultWalletId,
  }) {
    if (activeWallets.isEmpty) return null;
    final norm = normalizeVietnamese(clause);
    final matched = _findFirstWalletMention(norm, activeWallets);
    if (matched != null) return matched;
    return _findActiveWalletById(activeWallets, defaultWalletId) ??
        activeWallets.first;
  }

  WalletModel? _findActiveWalletById(
    List<WalletModel> activeWallets,
    String? id,
  ) {
    if (id == null || id.isEmpty) return null;
    for (final w in activeWallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  WalletModel? _findFirstWalletMention(
    String normalizedClause,
    List<WalletModel> activeWallets, {
    String? excludeId,
  }) {
    final mentions = _findAllWalletMentions(normalizedClause, activeWallets);
    for (final w in mentions) {
      if (w.id != excludeId) return w;
    }
    return null;
  }

  List<WalletModel> _findAllWalletMentions(
    String normalizedClause,
    List<WalletModel> activeWallets,
  ) {
    final hits = <({int index, int length, WalletModel wallet})>[];

    for (final wallet in activeWallets) {
      final normName = normalizeVietnamese(wallet.name);
      if (normName.isEmpty) continue;

      final candidateTerms = <String>{normName};
      for (final entry in _walletAliases.entries) {
        if (normName == entry.key ||
            normName.contains(entry.key) ||
            (entry.key == 'tien mat' && wallet.type == WalletType.cash)) {
          candidateTerms.addAll(entry.value);
        }
      }

      for (final term in candidateTerms) {
        final idx = _indexOfPhrase(normalizedClause, term);
        if (idx != -1) {
          hits.add((index: idx, length: term.length, wallet: wallet));
        }
      }
    }

    hits.sort((a, b) {
      final idxCmp = a.index.compareTo(b.index);
      if (idxCmp != 0) return idxCmp;
      return b.length.compareTo(a.length);
    });

    final unique = <WalletModel>[];
    final seenIds = <String>{};
    for (final hit in hits) {
      if (seenIds.add(hit.wallet.id)) {
        unique.add(hit.wallet);
      }
    }
    return unique;
  }

  CategoryModel? _resolveCategory({
    required String clause,
    required TransactionType type,
    required List<CategoryModel> activeCategories,
  }) {
    final matchingType = activeCategories
        .where((c) => c.type.dbValue == type.dbValue)
        .toList();
    if (matchingType.isEmpty) return null;

    final normClause = normalizeVietnamese(clause);

    // Ưu tiên 1: khớp trực tiếp tên danh mục hiện có (tên dài hơn ưu tiên trước, trừ "Khác").
    final sortedByLength = [...matchingType]
      ..sort(
        (a, b) => normalizeVietnamese(b.name)
            .length
            .compareTo(normalizeVietnamese(a.name).length),
      );
    for (final category in sortedByLength) {
      final normName = normalizeVietnamese(category.name);
      if (normName.isEmpty || normName == 'khac') continue;
      if (_containsPhrase(normClause, normName)) {
        return category;
      }
    }

    // Ưu tiên 2: từ điển từ khóa tiếng Việt theo loại giao dịch.
    final rules = type == TransactionType.income
        ? _incomeCategoryRules
        : _expenseCategoryRules;
    for (final rule in rules) {
      for (final kw in rule.keywords) {
        if (_containsPhrase(normClause, kw)) {
          final target = _findCategoryByNormalizedName(
            matchingType,
            rule.categoryName,
          );
          if (target != null) return target;
        }
      }
    }

    // Ưu tiên 3: danh mục "Khác" cùng loại.
    final fallbackId = type == TransactionType.income
        ? kDefaultOtherIncomeCategoryId
        : kDefaultOtherExpenseCategoryId;
    for (final category in matchingType) {
      if (category.id == fallbackId) return category;
    }
    for (final category in matchingType) {
      if (normalizeVietnamese(category.name) == 'khac') return category;
    }
    return matchingType.first;
  }

  CategoryModel? _findCategoryByNormalizedName(
    List<CategoryModel> categories,
    String targetNormName,
  ) {
    for (final category in categories) {
      if (normalizeVietnamese(category.name) == targetNormName) {
        return category;
      }
    }
    return null;
  }

  String _cleanNote(String rawClause, {required String fallbackLabel}) {
    var cleaned = rawClause
        .replaceAll(RegExp(r'^[,.;:\-\s]+|[,.;:\-\s]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) {
      cleaned = fallbackLabel;
    }
    if (cleaned.length > TransactionConstraints.maxNoteLength) {
      cleaned = cleaned.substring(0, TransactionConstraints.maxNoteLength).trim();
    }
    return cleaned;
  }

  bool _containsPhrase(String normalizedText, String normalizedPhrase) {
    return _indexOfPhrase(normalizedText, normalizedPhrase) != -1;
  }

  int _indexOfPhrase(String normalizedText, String normalizedPhrase) {
    if (normalizedPhrase.isEmpty) return -1;
    final escaped = RegExp.escape(normalizedPhrase);
    final match = RegExp(
      '(?<![a-z0-9])$escaped(?![a-z0-9])',
    ).firstMatch(normalizedText);
    return match?.start ?? -1;
  }

  /// Chuyển đổi ký tự tiếng Việt sang ASCII thường theo tỷ lệ 1:1 giữ nguyên vị trí index.
  String? _toAsciiLowerKeepLength(String input) {
    final lower = input.toLowerCase();
    if (lower.length != input.length) return null;

    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buffer.write(_asciiDiacriticMap[ch] ?? ch);
    }
    final result = buffer.toString();
    return result.length == input.length ? result : null;
  }
}

class _AmountMatch {
  const _AmountMatch({
    required this.amount,
    required this.startIndex,
    required this.endIndex,
    required this.hasExplicitUnit,
  });

  final int amount;
  final int startIndex;
  final int endIndex;
  final bool hasExplicitUnit;
}

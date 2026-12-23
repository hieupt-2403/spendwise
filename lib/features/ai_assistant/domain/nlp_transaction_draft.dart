import 'package:equatable/equatable.dart';

import '../../transactions/domain/transaction_model.dart';

/// Nguồn bóc tách giao dịch từ văn bản tự nhiên.
enum NlpParseSource {
  gemini,
  localFallback,
}

/// Bản nháp giao dịch tách từ NLP/Voice để người dùng rà soát trước khi lưu.
class NlpTransactionDraft extends Equatable {
  const NlpTransactionDraft({
    required this.localId,
    required this.type,
    required this.amount,
    this.walletId,
    this.toWalletId,
    this.categoryId,
    required this.occurredAt,
    required this.note,
    this.source = TransactionSource.nlp,
    this.isSelected = true,
    this.confidenceLabel,
    this.matchedCategoryName,
    this.matchedWalletName,
    this.matchedToWalletName,
  });

  final String localId;
  final TransactionType type;
  final int amount;
  final String? walletId;
  final String? toWalletId;
  final String? categoryId;
  final DateTime occurredAt;
  final String note;
  final TransactionSource source;
  final bool isSelected;
  final String? confidenceLabel;
  final String? matchedCategoryName;
  final String? matchedWalletName;
  final String? matchedToWalletName;

  bool get isAmountValid =>
      amount >= TransactionConstraints.minAmount &&
      amount <= TransactionConstraints.maxAmount;

  bool get isWalletValid => walletId != null && walletId!.trim().isNotEmpty;

  bool get isTransferValid =>
      type != TransactionType.transfer ||
      (isWalletValid &&
          toWalletId != null &&
          toWalletId!.trim().isNotEmpty &&
          toWalletId != walletId);

  bool get isCategoryValid =>
      type == TransactionType.transfer ||
      (categoryId != null && categoryId!.trim().isNotEmpty);

  bool get isValid =>
      isAmountValid && isWalletValid && isTransferValid && isCategoryValid;

  /// Thông báo lỗi cụ thể nếu bản nháp chưa đủ điều kiện lưu vào Drift.
  String? get validationWarning {
    if (!isAmountValid) {
      return 'Số tiền phải nằm trong khoảng 1 đến 999.999.999.999 ₫.';
    }
    if (!isWalletValid) {
      return 'Vui lòng chọn ví cho giao dịch này.';
    }
    if (type == TransactionType.transfer) {
      if (toWalletId == null || toWalletId!.trim().isEmpty) {
        return 'Chuyển khoản cần chọn ví đích khác ví nguồn.';
      }
      if (toWalletId == walletId) {
        return 'Ví đích phải khác ví nguồn.';
      }
    } else if (!isCategoryValid) {
      return 'Vui lòng chọn danh mục phù hợp.';
    }
    return null;
  }

  NlpTransactionDraft copyWith({
    String? localId,
    TransactionType? type,
    int? amount,
    String? walletId,
    String? toWalletId,
    String? categoryId,
    DateTime? occurredAt,
    String? note,
    TransactionSource? source,
    bool? isSelected,
    String? confidenceLabel,
    String? matchedCategoryName,
    String? matchedWalletName,
    String? matchedToWalletName,
    bool clearWalletId = false,
    bool clearToWalletId = false,
    bool clearCategoryId = false,
    bool clearConfidenceLabel = false,
    bool clearMatchedCategoryName = false,
    bool clearMatchedWalletName = false,
    bool clearMatchedToWalletName = false,
  }) {
    return NlpTransactionDraft(
      localId: localId ?? this.localId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      walletId: clearWalletId ? null : (walletId ?? this.walletId),
      toWalletId: clearToWalletId ? null : (toWalletId ?? this.toWalletId),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      occurredAt: occurredAt ?? this.occurredAt,
      note: note ?? this.note,
      source: source ?? this.source,
      isSelected: isSelected ?? this.isSelected,
      confidenceLabel: clearConfidenceLabel
          ? null
          : (confidenceLabel ?? this.confidenceLabel),
      matchedCategoryName: clearMatchedCategoryName
          ? null
          : (matchedCategoryName ?? this.matchedCategoryName),
      matchedWalletName: clearMatchedWalletName
          ? null
          : (matchedWalletName ?? this.matchedWalletName),
      matchedToWalletName: clearMatchedToWalletName
          ? null
          : (matchedToWalletName ?? this.matchedToWalletName),
    );
  }

  @override
  List<Object?> get props => [
        localId,
        type,
        amount,
        walletId,
        toWalletId,
        categoryId,
        occurredAt,
        note,
        source,
        isSelected,
        confidenceLabel,
        matchedCategoryName,
        matchedWalletName,
        matchedToWalletName,
      ];
}

/// Kết quả bóc tách một câu nhập liệu tự nhiên (có thể chứa 0..n bản nháp).
class NlpParseResult extends Equatable {
  const NlpParseResult({
    required this.drafts,
    required this.parseSource,
    this.noticeMessage,
  });

  final List<NlpTransactionDraft> drafts;
  final NlpParseSource parseSource;
  final String? noticeMessage;

  bool get isEmpty => drafts.isEmpty;
  bool get isFallback => parseSource == NlpParseSource.localFallback;

  @override
  List<Object?> get props => [drafts, parseSource, noticeMessage];
}

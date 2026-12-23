import 'package:equatable/equatable.dart';

/// Loại giao dịch khớp ràng buộc DB `transactions.type`.
enum TransactionType {
  expense('expense', 'Chi'),
  income('income', 'Thu'),
  transfer('transfer', 'Chuyển khoản');

  const TransactionType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static TransactionType fromDbValue(String value) {
    return switch (value) {
      'income' => TransactionType.income,
      'transfer' => TransactionType.transfer,
      _ => TransactionType.expense,
    };
  }
}

/// Nguồn tạo giao dịch khớp ràng buộc DB `transactions.source`.
enum TransactionSource {
  manual('manual', 'Nhập tay'),
  ocr('ocr', 'Quét hóa đơn'),
  nlp('nlp', 'Nhập thông minh'),
  recurring('recurring', 'Định kỳ'),
  voice('voice', 'Giọng nói');

  const TransactionSource(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static TransactionSource fromDbValue(String value) {
    return switch (value) {
      'ocr' => TransactionSource.ocr,
      'nlp' => TransactionSource.nlp,
      'recurring' => TransactionSource.recurring,
      'voice' => TransactionSource.voice,
      _ => TransactionSource.manual,
    };
  }
}

/// Các hằng số validation nghiệp vụ cho module Giao dịch (`011`).
abstract final class TransactionConstraints {
  static const int minAmount = 1;
  static const int maxAmount = 999999999999;
  static const int maxNoteLength = 200;
  static const int defaultPageSize = 30;
  static const Duration searchDebounce = Duration(milliseconds: 300);
  static const List<int> quickAmountIncrements = [
    10000,
    50000,
    100000,
    500000,
  ];
  static const int maxAttachmentWidth = 1280;
  static const int imageQuality = 80;
  static const int maxWebAttachmentBytes = 1500000;
}

/// Mô hình domain cho một giao dịch thu / chi / chuyển khoản.
class TransactionModel extends Equatable {
  const TransactionModel({
    required this.id,
    this.userId,
    required this.type,
    required this.amount,
    required this.walletId,
    this.toWalletId,
    this.categoryId,
    this.note,
    required this.occurredAt,
    this.attachmentPath,
    this.source = TransactionSource.manual,
    this.recurringRuleId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String? userId;
  final TransactionType type;
  final int amount;
  final String walletId;
  final String? toWalletId;
  final String? categoryId;
  final String? note;

  /// Thời điểm phát sinh giao dịch (lưu UTC trong DB).
  final DateTime occurredAt;
  final String? attachmentPath;
  final TransactionSource source;
  final String? recurringRuleId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
  bool get isTransfer => type == TransactionType.transfer;
  bool get hasAttachment =>
      attachmentPath != null && attachmentPath!.trim().isNotEmpty;

  @override
  List<Object?> get props => [
        id,
        userId,
        type,
        amount,
        walletId,
        toWalletId,
        categoryId,
        note,
        occurredAt,
        attachmentPath,
        source,
        recurringRuleId,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

/// Lựa chọn ví / danh mục dùng gần nhất theo loại giao dịch (lưu ở `app_settings`).
class LastUsedSelection extends Equatable {
  const LastUsedSelection({
    required this.walletId,
    this.secondaryId,
  });

  /// ID ví chính (hoặc ví nguồn với chuyển khoản).
  final String walletId;

  /// ID danh mục (với chi/thu) hoặc ID ví đích (với chuyển khoản).
  final String? secondaryId;

  @override
  List<Object?> get props => [walletId, secondaryId];
}

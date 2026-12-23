import 'package:equatable/equatable.dart';

/// Hằng số ràng buộc nghiệp vụ cho Chia tiền nhóm (`022`).
abstract final class SplitBillConstraints {
  static const int minParticipants = 2;
  static const int maxTitleLength = 60;
  static const int maxParticipantNameLength = 40;
  static const int minAmount = 1;
  static const int maxAmount = 999999999999;
  static const int maxNoteLength = 200;
}

/// Chia đều [totalAmount] cho [participantCount] người bằng số nguyên VND.
///
/// Phần dư (`totalAmount % count`) được phân bổ `+1 ₫` cho các người đầu tiên
/// để tổng các phần chia luôn bằng chính xác [totalAmount].
List<int> splitEquallyVnd(int totalAmount, int participantCount) {
  if (participantCount <= 0 || totalAmount <= 0) return const [];
  final base = totalAmount ~/ participantCount;
  final remainder = totalAmount % participantCount;
  return [
    for (var i = 0; i < participantCount; i++)
      base + (i < remainder ? 1 : 0),
  ];
}

class SplitBillParticipantInput extends Equatable {
  const SplitBillParticipantInput({
    required this.name,
    required this.shareAmount,
    this.isPaid = false,
  });

  final String name;
  final int shareAmount;
  final bool isPaid;

  @override
  List<Object?> get props => [name, shareAmount, isPaid];
}

class SplitBillModel extends Equatable {
  const SplitBillModel({
    required this.id,
    required this.title,
    required this.totalAmount,
    required this.occurredAt,
    this.note,
    this.transactionId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String title;
  final int totalAmount;
  final DateTime occurredAt;
  final String? note;
  final String? transactionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  @override
  List<Object?> get props => [
        id,
        title,
        totalAmount,
        occurredAt,
        note,
        transactionId,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

class SplitBillParticipantModel extends Equatable {
  const SplitBillParticipantModel({
    required this.id,
    required this.splitBillId,
    required this.name,
    required this.shareAmount,
    required this.isPaid,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String splitBillId;
  final String name;
  final int shareAmount;
  final bool isPaid;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  @override
  List<Object?> get props => [
        id,
        splitBillId,
        name,
        shareAmount,
        isPaid,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

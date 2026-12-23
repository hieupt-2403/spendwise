import 'package:equatable/equatable.dart';

/// Vai trò người gửi trong bảng `ai_chat_messages`.
enum AiChatRole {
  user('user'),
  assistant('assistant');

  const AiChatRole(this.dbValue);

  final String dbValue;

  static AiChatRole fromDbValue(String value) {
    return value == 'assistant' ? AiChatRole.assistant : AiChatRole.user;
  }
}

/// Model domain cho một tin nhắn trong hội thoại Trợ lý AI.
class AiChatMessageModel extends Equatable {
  const AiChatMessageModel({
    required this.id,
    this.userId,
    required this.role,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String? userId;
  final AiChatRole role;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isUser => role == AiChatRole.user;
  bool get isAssistant => role == AiChatRole.assistant;
  bool get isDeleted => deletedAt != null;

  @override
  List<Object?> get props => [
        id,
        userId,
        role,
        content,
        createdAt,
        updatedAt,
        deletedAt,
      ];
}

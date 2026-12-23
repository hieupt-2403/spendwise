import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/ai_chat_message_model.dart';

/// Bong bóng tin nhắn trong hội thoại Trợ lý AI.
class AiChatBubble extends StatelessWidget {
  const AiChatBubble({
    super.key,
    required this.message,
  });

  final AiChatMessageModel message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUser = message.isUser;
    final timeText = DateFormatter.formatTime(message.createdAt.toLocal());

    final bubbleColor =
        isUser ? colorScheme.primary : colorScheme.surfaceContainerHighest;
    final textColor =
        isUser ? colorScheme.onPrimary : colorScheme.onSurface;
    final metaColor = isUser
        ? colorScheme.onPrimary.withValues(alpha: 0.78)
        : colorScheme.onSurfaceVariant;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.large),
              topRight: const Radius.circular(AppRadius.large),
              bottomLeft: Radius.circular(
                isUser ? AppRadius.large : AppRadius.small,
              ),
              bottomRight: Radius.circular(
                isUser ? AppRadius.small : AppRadius.large,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isUser) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Trợ lý SpendWise',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              SelectableText(
                message.content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  timeText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: metaColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

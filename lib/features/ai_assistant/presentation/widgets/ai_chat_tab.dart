import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/ai_chat_message_model.dart';
import '../providers/ai_assistant_providers.dart';
import 'ai_chat_bubble.dart';

/// Tab 2: Chatbot Trợ lý Tài chính trên dữ liệu thật + lưu bền vững vào Drift.
class AiChatTab extends ConsumerStatefulWidget {
  const AiChatTab({super.key});

  @override
  ConsumerState<AiChatTab> createState() => _AiChatTabState();
}

class _AiChatTabState extends ConsumerState<AiChatTab> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendText(String rawText) async {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return;

    final chatState = ref.read(aiChatControllerProvider);
    if (chatState.isSending) return;

    _inputController.clear();
    final result = await ref
        .read(aiChatControllerProvider.notifier)
        .sendMessage(trimmed);
    if (!mounted) return;

    result.when(
      success: (_) => _scrollToBottom(),
      failure: (error) {
        _inputController.value = TextEditingValue(
          text: trimmed,
          selection: TextSelection.collapsed(offset: trimmed.length),
        );
        AppSnackbar.show(
          context,
          message: error.message,
          type: AppSnackbarType.error,
        );
      },
    );
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Xóa lịch sử hội thoại?',
      message:
          'Toàn bộ tin nhắn trò chuyện với Trợ lý AI sẽ bị xóa khỏi thiết bị và đồng bộ xóa khi trực tuyến.',
      variant: AppDialogVariant.destructive,
      confirmLabel: 'Xóa lịch sử',
      cancelLabel: 'Giữ lại',
    );
    if (confirmed != true || !mounted) return;

    final result =
        await ref.read(aiChatControllerProvider.notifier).clearHistory();
    if (!mounted) return;

    result.when(
      success: (_) {
        AppSnackbar.show(
          context,
          message: 'Đã xóa lịch sử trò chuyện.',
          type: AppSnackbarType.info,
        );
      },
      failure: (error) {
        AppSnackbar.show(
          context,
          message: error.message,
          type: AppSnackbarType.error,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<AiChatMessageModel>>>(aiChatMessagesProvider, (
      prev,
      next,
    ) {
      final prevLen = prev?.value?.length ?? 0;
      final nextLen = next.value?.length ?? 0;
      if (nextLen > prevLen) {
        _scrollToBottom();
      }
    });

    final messagesAsync = ref.watch(aiChatMessagesProvider);
    final chatState = ref.watch(aiChatControllerProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final messages = messagesAsync.value ?? const <AiChatMessageModel>[];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: chatState.isFallbackMode
                      ? semantic.warning.withValues(alpha: 0.14)
                      : colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: AppRadius.borderFull,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      chatState.isFallbackMode
                          ? Icons.offline_bolt_outlined
                          : Icons.auto_awesome_rounded,
                      size: 16,
                      color: chatState.isFallbackMode
                          ? semantic.warning
                          : colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      chatState.isFallbackMode
                          ? 'Trả lời cục bộ'
                          : 'Gemini AI',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: chatState.isFallbackMode
                            ? semantic.warning
                            : colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (messages.isNotEmpty)
                TextButton.icon(
                  onPressed:
                      chatState.isClearing ? null : _confirmClearHistory,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                    foregroundColor: semantic.danger,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Xóa lịch sử'),
                ),
            ],
          ),
        ),
        if (chatState.noticeMessage != null &&
            chatState.noticeMessage!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: semantic.warning.withValues(alpha: 0.1),
                borderRadius: AppRadius.borderMedium,
                border: Border.all(
                  color: semantic.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                chatState.noticeMessage!,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        Expanded(
          child: messagesAsync.when(
            loading: () => const AppLoading(
              variant: AppLoadingVariant.inline,
              message: 'Đang tải lịch sử trò chuyện...',
            ),
            error: (_, _) => AppErrorView(
              title: 'Không đọc được lịch sử trò chuyện',
              message: 'Đã xảy ra lỗi khi truy cập cơ sở dữ liệu cục bộ.',
              onRetry: () => ref.invalidate(aiChatMessagesProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        variant: AppCardVariant.tinted,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.smart_toy_outlined,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Hỏi đáp tài chính từ dữ liệu thật của bạn',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Tôi có thể tổng hợp thu chi tháng này, chỉ ra danh mục tốn kém nhất, cảnh báo ngân sách và gợi ý tiết kiệm — hoạt động ngay cả khi ngoại tuyến.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final suggestion
                                    in kAiChatQuickSuggestions)
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 16,
                                    ),
                                    label: Text(suggestion),
                                    onPressed: chatState.isSending
                                        ? null
                                        : () => _sendText(suggestion),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: items.length + (chatState.isSending ? 1 : 0),
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  if (index == items.length) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: AppRadius.borderLarge,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Trợ lý đang phân tích số liệu...',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return AiChatBubble(message: items[index]);
                },
              );
            },
          ),
        ),
        if (messages.isNotEmpty)
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: kAiChatQuickSuggestions.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final suggestion = kAiChatQuickSuggestions[index];
                return ActionChip(
                  label: Text(suggestion),
                  onPressed:
                      chatState.isSending ? null : () => _sendText(suggestion),
                );
              },
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _inputController,
                    hint: 'Đặt câu hỏi về thu chi, ngân sách, tiết kiệm...',
                    textInputAction: TextInputAction.send,
                    onSubmitted: _sendText,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.filled(
                  tooltip: 'Gửi câu hỏi',
                  onPressed: chatState.isSending
                      ? null
                      : () => _sendText(_inputController.text),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                  ),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

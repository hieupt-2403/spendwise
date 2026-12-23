import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/voice_input_service.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/domain/category_model.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../transactions/domain/transaction_model.dart';
import '../../../wallets/domain/wallet_model.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../domain/nlp_transaction_draft.dart';
import '../providers/ai_assistant_providers.dart';
import 'nlp_draft_card.dart';
import 'nlp_draft_edit_sheet.dart';

/// Tab 1: Nhập nhanh giao dịch tiếng Việt đa khoản (NLP + Voice abstraction).
class NlpQuickEntryTab extends ConsumerStatefulWidget {
  const NlpQuickEntryTab({super.key});

  @override
  ConsumerState<NlpQuickEntryTab> createState() => _NlpQuickEntryTabState();
}

class _NlpQuickEntryTabState extends ConsumerState<NlpQuickEntryTab> {
  static const List<String> _samplePrompts = [
    'Sáng ăn phở 45k, đổ xăng 80k, chiều nhận lương 12tr',
    'Hôm qua mua siêu thị 320k, cafe Highlands 55k',
    'Chuyển khoản 500k từ Tiền mặt sang Ngân hàng',
  ];

  late final TextEditingController _inputController;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(nlpQuickEntryControllerProvider).inputText;
    _inputController = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _handleVoiceInput() async {
    final outcome =
        await ref.read(nlpQuickEntryControllerProvider.notifier).listenVoice();
    if (!mounted) return;

    if (outcome.isRecognized) {
      AppSnackbar.show(
        context,
        message: 'Đã ghi nhận giọng nói, hãy bấm "Phân tích AI" để tạo bản nháp.',
        type: AppSnackbarType.success,
      );
      return;
    }

    final guidance = outcome.message?.trim();
    if (guidance != null && guidance.isNotEmpty) {
      AppSnackbar.show(
        context,
        message: guidance,
        type: outcome.status == VoiceListenStatus.unsupported
            ? AppSnackbarType.info
            : AppSnackbarType.warning,
        duration: const Duration(seconds: 6),
      );
    }
  }

  Future<void> _handleParse() async {
    FocusScope.of(context).unfocus();
    final text = _inputController.text;
    final controller = ref.read(nlpQuickEntryControllerProvider.notifier);
    final result = await controller.parseInput(text);
    if (!mounted) return;

    result.when(
      success: (parsed) {
        if (parsed.drafts.isEmpty &&
            (parsed.noticeMessage == null || parsed.noticeMessage!.isEmpty)) {
          AppSnackbar.show(
            context,
            message: 'Không tách được giao dịch hợp lệ từ nội dung vừa nhập.',
            type: AppSnackbarType.warning,
          );
        }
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

  Future<void> _handleEditDraft(NlpTransactionDraft draft) async {
    final wallets = ref.read(walletsProvider).value ?? const [];
    final categories = ref.read(categoriesProvider).value ?? const [];
    final updated = await NlpDraftEditSheet.show(
      context,
      draft: draft,
      wallets: wallets,
      categories: categories,
    );
    if (updated != null && mounted) {
      ref.read(nlpQuickEntryControllerProvider.notifier).updateDraft(updated);
    }
  }

  Future<void> _handleSaveSelected() async {
    final result = await ref
        .read(nlpQuickEntryControllerProvider.notifier)
        .saveSelectedDrafts();
    if (!mounted) return;

    if (result.savedCount > 0 && !result.hasErrors) {
      AppSnackbar.show(
        context,
        message: 'Đã lưu ${result.savedCount} giao dịch vào sổ thu chi.',
        type: AppSnackbarType.success,
      );
      return;
    }

    if (result.savedCount > 0 && result.hasErrors) {
      AppSnackbar.show(
        context,
        message:
            'Đã lưu ${result.savedCount} giao dịch; còn ${result.failedCount} khoản chưa lưu: ${result.errorMessage ?? ''}',
        type: AppSnackbarType.warning,
      );
      return;
    }

    if (result.errorMessage != null) {
      AppSnackbar.show(
        context,
        message: result.errorMessage!,
        type: AppSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<NlpQuickEntryState>(nlpQuickEntryControllerProvider, (
      prev,
      next,
    ) {
      if (prev?.inputText != next.inputText &&
          _inputController.text != next.inputText) {
        _inputController.value = TextEditingValue(
          text: next.inputText,
          selection: TextSelection.collapsed(offset: next.inputText.length),
        );
      }
    });

    final walletsAsync = ref.watch(walletsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final walletsMap =
        ref.watch(allWalletsMapProvider).value ??
        const <String, WalletWithBalance>{};
    final categoriesMap =
        ref.watch(allCategoriesMapProvider).value ??
        const <String, CategoryModel>{};
    final state = ref.watch(nlpQuickEntryControllerProvider);

    if (walletsAsync.hasError) {
      return AppErrorView(
        title: 'Không tải được danh sách ví',
        message: 'Vui lòng thử lại sau.',
        onRetry: () => ref.invalidate(walletsProvider),
      );
    }
    if (categoriesAsync.hasError) {
      return AppErrorView(
        title: 'Không tải được danh mục',
        message: 'Vui lòng thử lại sau.',
        onRetry: () => ref.invalidate(categoriesProvider),
      );
    }
    if (walletsAsync.isLoading || categoriesAsync.isLoading) {
      return const AppLoading(
        variant: AppLoadingVariant.inline,
        message: 'Đang chuẩn bị ví và danh mục...',
      );
    }

    final activeWallets = walletsAsync.value ?? const [];
    if (activeWallets.isEmpty) {
      return AppEmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Chưa có ví hoạt động',
        description:
            'Bạn cần tạo ít nhất một ví trước khi dùng Trợ lý AI để ghi nhận giao dịch.',
        actionLabel: 'Tạo ví mới',
        onAction: () => context.push(AppRoutes.walletNew),
      );
    }

    final inputPane = _buildInputPane(context, state);
    final draftsPane = _buildDraftsPane(
      context,
      state: state,
      walletsMap: walletsMap,
      categoriesMap: categoriesMap,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTwoColumn = constraints.maxWidth >= 840;
        if (isTwoColumn) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: inputPane),
                const SizedBox(width: AppSpacing.xl),
                Expanded(flex: 6, child: draftsPane),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              inputPane,
              const SizedBox(height: AppSpacing.xl),
              draftsPane,
            ],
          ),
        );
      },
    );
  }

  Widget _buildInputPane(BuildContext context, NlpQuickEntryState state) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = ref.read(nlpQuickEntryControllerProvider.notifier);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: colorScheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Nhập nhanh bằng tiếng Việt tự nhiên',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Hỗ trợ nhiều khoản trong một câu, đơn vị k/tr/củ/xị, ngày hôm qua/dd-MM và chuyển khoản giữa các ví.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _inputController,
            variant: AppTextFieldVariant.multiline,
            label: 'Mô tả giao dịch',
            hint:
                'Ví dụ: Sáng ăn phở 45k, đổ xăng 80k, chiều nhận lương 12tr',
            onChanged: (value) => controller.setInputText(
              value,
              source: TransactionSource.nlp,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final sample in _samplePrompts)
                ActionChip(
                  label: Text(
                    sample,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: () {
                    _inputController.value = TextEditingValue(
                      text: sample,
                      selection: TextSelection.collapsed(offset: sample.length),
                    );
                    controller.setInputText(
                      sample,
                      source: TransactionSource.nlp,
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Nhập bằng giọng nói',
                onPressed: state.isListeningVoice || state.isParsing
                    ? null
                    : _handleVoiceInput,
                style: IconButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouchTarget,
                    AppSpacing.minTouchTarget,
                  ),
                ),
                icon: state.isListeningVoice
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.mic_none_rounded),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  label: 'Phân tích AI',
                  icon: Icons.auto_awesome_rounded,
                  isLoading: state.isParsing,
                  onPressed: state.isSaving ? null : _handleParse,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDraftsPane(
    BuildContext context, {
    required NlpQuickEntryState state,
    required Map<String, WalletWithBalance> walletsMap,
    required Map<String, CategoryModel> categoriesMap,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final controller = ref.read(nlpQuickEntryControllerProvider.notifier);

    final allSelected =
        state.drafts.isNotEmpty && state.selectedCount == state.drafts.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.noticeMessage != null &&
            state.noticeMessage!.trim().isNotEmpty) ...[
          _NoticeBanner(
            message: state.noticeMessage!,
            icon: state.parseSource == NlpParseSource.localFallback
                ? Icons.offline_bolt_outlined
                : Icons.info_outline_rounded,
            accentColor: state.parseSource == NlpParseSource.localFallback
                ? semantic.warning
                : colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.errorMessage != null &&
            state.errorMessage!.trim().isNotEmpty) ...[
          _NoticeBanner(
            message: state.errorMessage!,
            icon: Icons.error_outline_rounded,
            accentColor: semantic.danger,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.drafts.isEmpty)
          const AppCard(
            variant: AppCardVariant.tinted,
            child: AppEmptyState(
              variant: AppEmptyStateVariant.inline,
              icon: Icons.receipt_long_outlined,
              title: 'Chưa có bản nháp giao dịch',
              description:
                  'Nhập mô tả chi tiêu hoặc bấm một ví dụ gợi ý rồi chọn "Phân tích AI". Mọi bản nháp luôn chờ bạn xác nhận trước khi lưu.',
            ),
          )
        else ...[
          AppSectionHeader(
            title: 'Bản nháp chờ xác nhận (${state.drafts.length})',
            subtitle: 'Chạm vào từng khoản để chỉnh sửa loại, ví, danh mục hoặc ngày',
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => controller.selectAllDrafts(!allSelected),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppSpacing.minTouchTarget),
                ),
                icon: Icon(
                  allSelected
                      ? Icons.check_box_outlined
                      : Icons.check_box_outline_blank_rounded,
                ),
                label: Text(allSelected ? 'Bỏ chọn tất cả' : 'Chọn tất cả'),
              ),
              TextButton.icon(
                onPressed: state.isSaving ? null : controller.clearDrafts,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppSpacing.minTouchTarget),
                ),
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Xóa danh sách'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final draft in state.drafts) ...[
            NlpDraftCard(
              draft: draft,
              walletsMap: walletsMap,
              categoriesMap: categoriesMap,
              onToggleSelected: () =>
                  controller.toggleDraftSelection(draft.localId),
              onEdit: () => _handleEditDraft(draft),
              onRemove: () => controller.removeDraft(draft.localId),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Lưu đã chọn (${state.selectedCount})',
            icon: Icons.check_circle_outline_rounded,
            isFullWidth: true,
            isLoading: state.isSaving,
            onPressed: state.canSaveSelected ? _handleSaveSelected : null,
          ),
        ],
      ],
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.message,
    required this.icon,
    required this.accentColor,
  });

  final String message;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.1),
        borderRadius: AppRadius.borderMedium,
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accentColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

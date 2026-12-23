import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../sync/domain/sync_models.dart';
import '../../../sync/presentation/providers/sync_providers.dart';
import '../../domain/auth_models.dart';
import '../../domain/auth_validators.dart';
import '../providers/auth_providers.dart';

/// Thẻ hiển thị trạng thái Tài khoản / Guest, chỉnh sửa tên hiển thị, trạng thái Sync và Đăng xuất.
class AccountSyncCard extends ConsumerWidget {
  const AccountSyncCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    // Short-circuit tuyệt đối ở chế độ Guest để không chạm DB hay connectivity_plus.
    if (session.status != AuthStatus.authenticated) {
      return const _GuestAccountCard();
    }
    return _AuthenticatedAccountCard(session: session);
  }
}

class _GuestAccountCard extends StatelessWidget {
  const _GuestAccountCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: semantic.warning.withValues(alpha: 0.14),
                  borderRadius: AppRadius.borderMedium,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: semantic.warning,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Đang dùng chế độ Guest',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Dữ liệu chỉ lưu trên thiết bị này',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Đăng nhập hoặc tạo tài khoản để sao lưu an toàn và đồng bộ dữ liệu chi tiêu giữa Android và Web.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Đăng nhập / Đăng ký',
            icon: Icons.cloud_upload_outlined,
            isFullWidth: true,
            onPressed: () => context.push(AppRoutes.authPath(mode: 'upgrade')),
          ),
        ],
      ),
    );
  }
}

class _AuthenticatedAccountCard extends ConsumerStatefulWidget {
  const _AuthenticatedAccountCard({required this.session});

  final AuthSession session;

  @override
  ConsumerState<_AuthenticatedAccountCard> createState() =>
      _AuthenticatedAccountCardState();
}

class _AuthenticatedAccountCardState
    extends ConsumerState<_AuthenticatedAccountCard> {
  bool _isSigningOut = false;

  Future<void> _showEditDisplayNameDialog(String currentName) async {
    final userId = widget.session.userId;
    if (userId == null) return;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditDisplayNameDialog(
        userId: userId,
        initialName: currentName,
      ),
    );

    if (saved == true && mounted) {
      AppSnackbar.show(
        context,
        message: 'Đã cập nhật tên hiển thị.',
        type: AppSnackbarType.success,
      );
    }
  }

  Future<void> _handleSignOutPressed() async {
    if (_isSigningOut) return;
    final userId = widget.session.userId;
    final pendingCount = await ref
        .read(syncRepositoryProvider)
        .getPendingCount(userId);
    if (!mounted) return;

    if (pendingCount <= 0) {
      final confirmed = await AppDialog.show(
        context,
        title: 'Đăng xuất tài khoản?',
        message:
            'Dữ liệu cá nhân trên thiết bị sẽ được dọn sạch để bảo mật. 11 danh mục mặc định và cài đặt giao diện vẫn được giữ lại.',
        variant: AppDialogVariant.destructive,
        confirmLabel: 'Đăng xuất',
      );
      if (confirmed != true || !mounted) return;
      await _performSignOut(SignOutChoice.discardAndSignOut);
      return;
    }

    final choice = await showDialog<SignOutChoice>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.borderLarge,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: ResponsiveBreakpoints.dialogMinWidth,
            maxWidth: ResponsiveBreakpoints.dialogMaxWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cảnh báo dữ liệu chưa đồng bộ',
                  style: Theme.of(dialogContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Bạn đang có $pendingCount thay đổi chưa được đồng bộ lên đám mây. Vui lòng chọn cách xử lý trước khi đăng xuất:',
                  style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(dialogContext)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Đồng bộ ngay rồi đăng xuất',
                  icon: Icons.cloud_upload_rounded,
                  isFullWidth: true,
                  onPressed: () => Navigator.of(dialogContext)
                      .pop(SignOutChoice.syncAndSignOut),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Đăng xuất và bỏ thay đổi chưa đồng bộ',
                  variant: AppButtonVariant.danger,
                  isFullWidth: true,
                  onPressed: () => Navigator.of(dialogContext)
                      .pop(SignOutChoice.discardAndSignOut),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Hủy',
                  variant: AppButtonVariant.text,
                  isFullWidth: true,
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(SignOutChoice.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (choice == null || choice == SignOutChoice.cancel || !mounted) {
      return;
    }
    await _performSignOut(choice);
  }

  Future<void> _performSignOut(SignOutChoice choice) async {
    setState(() => _isSigningOut = true);
    final result = await ref.read(authSessionProvider.notifier).signOut(
          choice: choice,
          onSyncBeforeSignOut: choice == SignOutChoice.syncAndSignOut
              ? () => ref.read(syncControllerProvider.notifier).syncNow()
              : null,
        );
    if (!mounted) return;
    setState(() => _isSigningOut = false);

    if (result.isFailure) {
      AppSnackbar.show(
        context,
        message: result.errorOrNull?.message ??
            'Không thể hoàn tất đăng xuất. Vui lòng thử lại.',
        type: AppSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final profileAsync = ref.watch(userProfileProvider);
    final syncState = ref.watch(syncControllerProvider);

    final profile = profileAsync.value;
    final displayName = profile?.displayName ??
        widget.session.displayName ??
        AuthValidators.defaultDisplayName;
    final email = widget.session.email ?? '';
    final providerLabel =
        widget.session.provider?.displayLabel ?? 'Email & Mật khẩu';
    final currency = profile?.currency ?? 'VND';

    final (syncIcon, syncColor, syncTitle, syncSubtitle) =
        _describeSyncState(syncState, colorScheme, semantic);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: AppRadius.borderFull,
                ),
                child: Icon(
                  Icons.person_rounded,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        email,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Chỉnh sửa tên hiển thị',
                onPressed: _isSigningOut
                    ? null
                    : () => _showEditDisplayNameDialog(displayName),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _InfoBadge(
                icon: Icons.verified_user_outlined,
                label: providerLabel,
              ),
              _InfoBadge(
                icon: Icons.payments_outlined,
                label: 'Tiền tệ: $currency',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            variant: AppCardVariant.tinted,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (syncState.phase == SyncPhase.syncing)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  )
                else
                  Icon(syncIcon, color: syncColor, size: 22),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(syncTitle, style: theme.textTheme.titleSmall),
                      if (syncSubtitle != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          syncSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (syncState.conflictCount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              variant: AppCardVariant.tinted,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: semantic.warning,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Có ${syncState.conflictCount} bản ghi xung đột được giữ an toàn để tránh sai lệch số dư.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.end,
            children: [
              AppButton(
                label: 'Đồng bộ ngay',
                variant: AppButtonVariant.secondary,
                icon: Icons.sync_rounded,
                isLoading: syncState.phase == SyncPhase.syncing,
                onPressed: _isSigningOut
                    ? null
                    : () async {
                        final res = await ref
                            .read(syncControllerProvider.notifier)
                            .syncNow();
                        if (!context.mounted) return;
                        res.when(
                          success: (_) => AppSnackbar.show(
                            context,
                            message: 'Đồng bộ dữ liệu hoàn tất.',
                            type: AppSnackbarType.success,
                          ),
                          failure: (err) => AppSnackbar.show(
                            context,
                            message: err.message,
                            type: AppSnackbarType.error,
                          ),
                        );
                      },
              ),
              AppButton(
                label: 'Đăng xuất',
                variant: AppButtonVariant.danger,
                icon: Icons.logout_rounded,
                isLoading: _isSigningOut,
                onPressed: _handleSignOutPressed,
              ),
            ],
          ),
        ],
      ),
    );
  }

  (IconData, Color, String, String?) _describeSyncState(
    SyncStateSnapshot syncState,
    ColorScheme colorScheme,
    AppSemanticColors semantic,
  ) {
    final pendingText = syncState.pendingCount > 0
        ? '${syncState.pendingCount} mục chờ đồng bộ'
        : null;

    switch (syncState.phase) {
      case SyncPhase.syncing:
        return (
          Icons.sync_rounded,
          colorScheme.primary,
          'Đang đồng bộ...',
          pendingText,
        );
      case SyncPhase.synced:
        final lastText = syncState.lastSyncedAt == null
            ? 'Vừa đồng bộ xong'
            : 'Lần cuối: ${DateFormatter.formatDateTime(syncState.lastSyncedAt!.toLocal())}';
        return (
          Icons.cloud_done_rounded,
          semantic.success,
          'Đã đồng bộ',
          pendingText == null ? lastText : '$lastText • $pendingText',
        );
      case SyncPhase.offline:
        return (
          Icons.cloud_off_rounded,
          semantic.warning,
          'Đang ngoại tuyến / Chờ đồng bộ',
          pendingText ?? 'Dữ liệu cục bộ vẫn được lưu an toàn.',
        );
      case SyncPhase.error:
        return (
          Icons.sync_problem_rounded,
          semantic.danger,
          'Lỗi đồng bộ',
          syncState.errorMessage ?? 'Vui lòng bấm "Đồng bộ ngay" để thử lại.',
        );
      case SyncPhase.unconfigured:
        return (
          Icons.cloud_off_outlined,
          semantic.warning,
          'Chưa cấu hình đồng bộ đám mây',
          pendingText ?? 'Dữ liệu hiện được lưu an toàn trên thiết bị.',
        );
      case SyncPhase.idle:
        return (
          Icons.cloud_queue_rounded,
          colorScheme.primary,
          'Sẵn sàng đồng bộ',
          pendingText,
        );
    }
  }
}

class _EditDisplayNameDialog extends ConsumerStatefulWidget {
  const _EditDisplayNameDialog({
    required this.userId,
    required this.initialName,
  });

  final String userId;
  final String initialName;

  @override
  ConsumerState<_EditDisplayNameDialog> createState() =>
      _EditDisplayNameDialogState();
}

class _EditDisplayNameDialogState
    extends ConsumerState<_EditDisplayNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final result = await ref.read(profileRepositoryProvider).updateDisplayName(
          userId: widget.userId,
          displayName: _controller.text,
        );

    if (!mounted) return;
    result.when(
      success: (_) => Navigator.of(context).pop(true),
      failure: (error) {
        setState(() {
          _isSaving = false;
          _errorText = error.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);

    return PopScope(
      canPop: !_isSaving,
      child: Dialog(
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.borderLarge,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: ResponsiveBreakpoints.dialogMinWidth,
            maxWidth: ResponsiveBreakpoints.dialogMaxWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Chỉnh sửa tên hiển thị',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _controller,
                    label: 'Tên hiển thị',
                    hint: 'Nhập tên mới (tối đa 50 ký tự)',
                    prefixIcon: Icons.badge_outlined,
                    enabled: !_isSaving,
                    validator: (v) => AuthValidators.validateDisplayName(
                      v,
                      required: true,
                    ),
                    onSubmitted: (_) => _save(),
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _errorText!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppButton(
                        label: 'Hủy',
                        variant: AppButtonVariant.text,
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(false),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppButton(
                        label: 'Lưu',
                        isLoading: _isSaving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

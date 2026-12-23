import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/auth_validators.dart';
import '../providers/auth_providers.dart';

/// Màn hình đặt lại mật khẩu mới sau khi người dùng mở liên kết khôi phục.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({
    super.key,
    this.initialError,
  });

  final String? initialError;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _errorMessage = widget.initialError;
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(authSessionProvider.notifier)
        .updatePassword(_passwordController.text);

    if (!mounted) return;
    result.when(
      success: (_) {
        setState(() {
          _isSubmitting = false;
        });
        AppSnackbar.show(
          context,
          message: 'Đã cập nhật mật khẩu mới thành công.',
          type: AppSnackbarType.success,
        );
        context.go(AppRoutes.overview);
      },
      failure: (error) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = error.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final notice = ref.watch(authNoticeProvider);
    final effectiveError = _errorMessage ?? (notice?.isError == true ? notice?.message : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Đặt lại mật khẩu'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ResponsiveBreakpoints.maxFormWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (effectiveError != null && effectiveError.isNotEmpty) ...[
                    AppCard(
                      variant: AppCardVariant.tinted,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: semantic.danger,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  effectiveError,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: semantic.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppButton(
                            label: 'Yêu cầu gửi lại email khôi phục',
                            variant: AppButtonVariant.secondary,
                            isFullWidth: true,
                            onPressed: () {
                              ref.read(authNoticeProvider.notifier).clear();
                              context.go(AppRoutes.forgotPasswordPath());
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  AppCard(
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Tạo mật khẩu mới',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Mật khẩu mới cần có ít nhất 8 ký tự để bảo vệ dữ liệu tài chính của bạn.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppTextField(
                            controller: _passwordController,
                            label: 'Mật khẩu mới',
                            hint: 'Tối thiểu 8 ký tự',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            enabled: !_isSubmitting,
                            validator: AuthValidators.validatePassword,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Hiện mật khẩu'
                                  : 'Ẩn mật khẩu',
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _confirmController,
                            label: 'Xác nhận mật khẩu mới',
                            hint: 'Nhập lại mật khẩu mới',
                            prefixIcon: Icons.lock_reset_rounded,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.done,
                            enabled: !_isSubmitting,
                            validator: (value) =>
                                AuthValidators.validateConfirmPassword(
                              value,
                              _passwordController.text,
                            ),
                            onSubmitted: (_) => _submit(),
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirm
                                  ? 'Hiện mật khẩu'
                                  : 'Ẩn mật khẩu',
                              onPressed: () {
                                setState(() {
                                  _obscureConfirm = !_obscureConfirm;
                                });
                              },
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'Lưu mật khẩu mới',
                            isLoading: _isSubmitting,
                            isFullWidth: true,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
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

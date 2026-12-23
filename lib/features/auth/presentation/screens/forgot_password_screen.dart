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

/// Màn hình gửi email hướng dẫn đặt lại mật khẩu.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.initialEmail,
    this.initialError,
  });

  final String? initialEmail;
  final String? initialError;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _isSubmitting = false;
  bool _emailSent = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    _errorMessage = widget.initialError;
  }

  @override
  void dispose() {
    _emailController.dispose();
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
        .sendPasswordResetEmail(_emailController.text.trim());

    if (!mounted) return;
    result.when(
      success: (_) {
        setState(() {
          _isSubmitting = false;
          _emailSent = true;
        });
        AppSnackbar.show(
          context,
          message: 'Đã gửi hướng dẫn đặt lại mật khẩu tới email của bạn.',
          type: AppSnackbarType.success,
        );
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quên mật khẩu'),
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
                  if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
                    AppCard(
                      variant: AppCardVariant.tinted,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: semantic.danger,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: semantic.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (_emailSent) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(
                            Icons.mark_email_read_outlined,
                            size: 40,
                            color: semantic.success,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Kiểm tra hộp thư của bạn',
                            style: theme.textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Chúng tôi đã gửi liên kết đặt lại mật khẩu tới ${_emailController.text.trim()}. Vui lòng kiểm tra cả thư mục Spam nếu chưa thấy.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'Gửi lại hướng dẫn',
                            variant: AppButtonVariant.secondary,
                            isLoading: _isSubmitting,
                            isFullWidth: true,
                            onPressed: _submit,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: 'Quay lại Đăng nhập',
                            variant: AppButtonVariant.text,
                            isFullWidth: true,
                            onPressed: () => context.go(
                              AppRoutes.authPath(
                                mode: 'login',
                                email: _emailController.text.trim(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    AppCard(
                      child: Form(
                        key: _formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Khôi phục quyền truy cập',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Nhập địa chỉ email đã đăng ký để nhận liên kết đặt lại mật khẩu mới.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              controller: _emailController,
                              label: 'Email',
                              hint: 'ten@example.com',
                              prefixIcon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
                              enabled: !_isSubmitting,
                              validator: AuthValidators.validateEmail,
                              onSubmitted: (_) => _submit(),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: 'Gửi hướng dẫn đặt lại mật khẩu',
                              isLoading: _isSubmitting,
                              isFullWidth: true,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

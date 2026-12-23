import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/supabase/supabase_gateway.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/auth_validators.dart';
import '../providers/auth_providers.dart';

enum _AuthTabMode {
  login,
  signup,
}

/// Màn hình Chào mừng & Xác thực (Đăng nhập, Đăng ký, Google OAuth, Guest & Nâng cấp).
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({
    super.key,
    this.initialMode = 'login',
    this.initialEmail,
    this.initialError,
  });

  final String initialMode;
  final String? initialEmail;
  final String? initialError;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _displayNameController = TextEditingController();

  late _AuthTabMode _tabMode;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  bool _isEnteringGuest = false;
  String? _inlineError;

  bool get _isUpgradeMode => widget.initialMode == 'upgrade';

  @override
  void initState() {
    super.initState();
    _tabMode = widget.initialMode == 'signup'
        ? _AuthTabMode.signup
        : _AuthTabMode.login;
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    _inlineError = widget.initialError;
  }

  @override
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode &&
        widget.initialMode == 'signup') {
      setState(() {
        _tabMode = _AuthTabMode.signup;
      });
    }
    if (oldWidget.initialEmail != widget.initialEmail &&
        widget.initialEmail != null) {
      _emailController.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _submitEmailAuth() async {
    final isOAuthLoading = ref.read(oauthInProgressProvider);
    if (_isSubmitting || _isEnteringGuest || isOAuthLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _inlineError = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final controller = ref.read(authSessionProvider.notifier);

    if (_tabMode == _AuthTabMode.login) {
      final result = await controller.signInWithEmail(
        email: email,
        password: password,
      );
      if (!mounted) return;
      result.when(
        success: (_) {
          setState(() => _isSubmitting = false);
          if (_isUpgradeMode) {
            AppSnackbar.show(
              context,
              message:
                  'Đã nâng cấp tài khoản và hợp nhất dữ liệu thành công.',
              type: AppSnackbarType.success,
            );
          }
        },
        failure: (error) {
          setState(() {
            _isSubmitting = false;
            _inlineError = error.message;
          });
        },
      );
      return;
    }

    final displayName = _displayNameController.text.trim();
    final result = await controller.signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName.isEmpty ? null : displayName,
    );
    if (!mounted) return;
    result.when(
      success: (outcome) {
        setState(() => _isSubmitting = false);
        if (outcome.requiresEmailVerification) {
          context.go(AppRoutes.verifyEmailPath(email: outcome.email));
        } else if (_isUpgradeMode) {
          AppSnackbar.show(
            context,
            message:
                'Tạo tài khoản và hợp nhất dữ liệu thành công.',
            type: AppSnackbarType.success,
          );
        }
      },
      failure: (error) {
        setState(() {
          _isSubmitting = false;
          _inlineError = error.message;
        });
      },
    );
  }

  Future<void> _continueWithGoogle() async {
    final isOAuthLoading = ref.read(oauthInProgressProvider);
    if (_isSubmitting || _isEnteringGuest || isOAuthLoading) return;

    setState(() {
      _inlineError = null;
    });

    final result =
        await ref.read(authSessionProvider.notifier).startGoogleOAuth();
    if (!mounted) return;
    if (result.isFailure) {
      setState(() {
        _inlineError = result.errorOrNull?.message;
      });
    }
  }

  Future<void> _enterGuestMode() async {
    final isOAuthLoading = ref.read(oauthInProgressProvider);
    if (_isSubmitting || _isEnteringGuest || isOAuthLoading) return;

    if (_isUpgradeMode) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.overview);
      }
      return;
    }

    setState(() {
      _isEnteringGuest = true;
      _inlineError = null;
    });

    final result =
        await ref.read(authSessionProvider.notifier).enterGuestMode();
    if (!mounted) return;
    result.when(
      success: (_) {
        setState(() => _isEnteringGuest = false);
        GoRouter.maybeOf(context)?.go(AppRoutes.overview);
      },
      failure: (error) {
        setState(() {
          _isEnteringGuest = false;
          _inlineError = error.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final isCloudAvailable = ref.watch(supabaseGatewayProvider).isAvailable;
    final isOAuthLoading = ref.watch(oauthInProgressProvider);
    final isBusy = _isSubmitting || _isEnteringGuest || isOAuthLoading;

    ref.listen<AuthCallbackNotice?>(authNoticeProvider, (prev, next) {
      if (next == null || !mounted) return;
      AppSnackbar.show(
        context,
        message: next.message,
        type: next.isError ? AppSnackbarType.error : AppSnackbarType.info,
      );
      setState(() {
        _inlineError = next.isError ? next.message : null;
      });
      ref.read(authNoticeProvider.notifier).clear();
    });

    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = ResponsiveBreakpoints.horizontalPadding(screenWidth);

    return Scaffold(
      appBar: _isUpgradeMode
          ? AppBar(
              title: const Text('Nâng cấp tài khoản'),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPad,
            vertical: AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ResponsiveBreakpoints.maxFormWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_isUpgradeMode) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.14),
                          borderRadius: AppRadius.borderLarge,
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 32,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Chào mừng đến SpendWise',
                      style: theme.textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Quản lý chi tiêu thông minh, đồng bộ an toàn giữa Android và Web.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ] else ...[
                    AppCard(
                      variant: AppCardVariant.tinted,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.merge_type_rounded,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Toàn bộ ví, danh mục riêng và giao dịch bạn đã tạo ở chế độ Guest sẽ được giữ nguyên và đồng bộ lên tài khoản.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (!isCloudAvailable) ...[
                    AppCard(
                      variant: AppCardVariant.tinted,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            color: semantic.warning,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Dịch vụ đám mây tạm thời không khả dụng vì chưa cấu hình môi trường. Bạn vẫn có thể dùng thử ngay ở chế độ Guest.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (_inlineError != null && _inlineError!.isNotEmpty) ...[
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
                              _inlineError!,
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
                  AppCard(
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<_AuthTabMode>(
                            segments: const [
                              ButtonSegment<_AuthTabMode>(
                                value: _AuthTabMode.login,
                                label: Text('Đăng nhập'),
                                icon: Icon(Icons.login_rounded),
                              ),
                              ButtonSegment<_AuthTabMode>(
                                value: _AuthTabMode.signup,
                                label: Text('Đăng ký'),
                                icon: Icon(Icons.person_add_outlined),
                              ),
                            ],
                            selected: {_tabMode},
                            onSelectionChanged: isBusy
                                ? null
                                : (selection) {
                                    if (selection.isNotEmpty) {
                                      setState(() {
                                        _tabMode = selection.first;
                                        _inlineError = null;
                                      });
                                    }
                                  },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          if (_tabMode == _AuthTabMode.signup) ...[
                            AppTextField(
                              controller: _displayNameController,
                              label: 'Tên hiển thị (tùy chọn)',
                              hint: 'Ví dụ: Minh Dương',
                              prefixIcon: Icons.badge_outlined,
                              textInputAction: TextInputAction.next,
                              enabled: !isBusy,
                              validator: AuthValidators.validateDisplayName,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          AppTextField(
                            controller: _emailController,
                            label: 'Email',
                            hint: 'ten@example.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !isBusy,
                            validator: AuthValidators.validateEmail,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _passwordController,
                            label: 'Mật khẩu',
                            hint: 'Tối thiểu 8 ký tự',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            textInputAction: _tabMode == _AuthTabMode.signup
                                ? TextInputAction.next
                                : TextInputAction.done,
                            enabled: !isBusy,
                            validator: AuthValidators.validatePassword,
                            onSubmitted: _tabMode == _AuthTabMode.login
                                ? (_) => _submitEmailAuth()
                                : null,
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
                          if (_tabMode == _AuthTabMode.signup) ...[
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              controller: _confirmPasswordController,
                              label: 'Xác nhận mật khẩu',
                              hint: 'Nhập lại mật khẩu',
                              prefixIcon: Icons.lock_reset_rounded,
                              obscureText: _obscureConfirm,
                              textInputAction: TextInputAction.done,
                              enabled: !isBusy,
                              validator: (value) =>
                                  AuthValidators.validateConfirmPassword(
                                value,
                                _passwordController.text,
                              ),
                              onSubmitted: (_) => _submitEmailAuth(),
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
                          ],
                          if (_tabMode == _AuthTabMode.login) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Align(
                              alignment: Alignment.centerRight,
                              child: AppButton(
                                label: 'Quên mật khẩu?',
                                variant: AppButtonVariant.text,
                                onPressed: isBusy
                                    ? null
                                    : () => context.push(
                                          AppRoutes.forgotPasswordPath(
                                            email: _emailController.text.trim(),
                                          ),
                                        ),
                              ),
                            ),
                          ] else
                            const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: _tabMode == _AuthTabMode.login
                                ? 'Đăng nhập'
                                : 'Tạo tài khoản',
                            isLoading: _isSubmitting,
                            isFullWidth: true,
                            onPressed: isBusy ? null : _submitEmailAuth,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                ),
                                child: Text(
                                  'hoặc',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppButton(
                            label: 'Tiếp tục với Google',
                            variant: AppButtonVariant.secondary,
                            icon: Icons.g_mobiledata_rounded,
                            isLoading: isOAuthLoading,
                            isFullWidth: true,
                            onPressed: isBusy ? null : _continueWithGoogle,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: _isUpgradeMode
                        ? 'Tiếp tục dùng chế độ Guest'
                        : 'Dùng thử không cần tài khoản',
                    variant: AppButtonVariant.text,
                    icon: Icons.explore_outlined,
                    isLoading: _isEnteringGuest,
                    isFullWidth: true,
                    onPressed: isBusy ? null : _enterGuestMode,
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

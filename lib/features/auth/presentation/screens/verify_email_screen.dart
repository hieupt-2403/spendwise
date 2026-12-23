import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../providers/auth_providers.dart';

/// Màn hình hướng dẫn xác minh email và gửi lại email xác nhận (cooldown 60 giây).
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.initialError,
  });

  final String email;
  final String? initialError;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  static const int _cooldownDurationSeconds = 60;

  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  bool _isSending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _errorMessage = widget.initialError;
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() {
      _cooldownSeconds = _cooldownDurationSeconds;
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() {
          _cooldownSeconds = 0;
        });
      } else {
        setState(() {
          _cooldownSeconds--;
        });
      }
    });
  }

  Future<void> _resend() async {
    if (_isSending || _cooldownSeconds > 0 || widget.email.trim().isEmpty) {
      return;
    }

    setState(() {
      _isSending = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(authSessionProvider.notifier)
        .resendVerificationEmail(widget.email.trim());

    if (!mounted) return;
    result.when(
      success: (_) {
        setState(() {
          _isSending = false;
        });
        _startCooldown();
        AppSnackbar.show(
          context,
          message: 'Đã gửi lại email xác minh. Vui lòng kiểm tra hộp thư.',
          type: AppSnackbarType.success,
        );
      },
      failure: (error) {
        setState(() {
          _isSending = false;
          _errorMessage = error.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final canResend =
        !_isSending && _cooldownSeconds == 0 && widget.email.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Xác minh email'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ResponsiveBreakpoints.maxFormWidth,
              ),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.mark_email_unread_outlined,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Xác nhận địa chỉ email',
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.email.trim().isEmpty
                          ? 'Vui lòng kiểm tra hộp thư của bạn và nhấn vào liên kết xác minh để hoàn tất kích hoạt tài khoản.'
                          : 'Chúng tôi đã gửi liên kết xác minh tới ${widget.email.trim()}. Vui lòng mở email và xác nhận để bắt đầu đồng bộ đám mây.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppCard(
                        variant: AppCardVariant.tinted,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: semantic.danger,
                            ),
                            const SizedBox(width: AppSpacing.sm),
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
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: _cooldownSeconds > 0
                          ? 'Gửi lại email xác minh (${_cooldownSeconds}s)'
                          : 'Gửi lại email xác minh',
                      icon: Icons.send_outlined,
                      isLoading: _isSending,
                      isFullWidth: true,
                      onPressed: canResend ? _resend : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Quay lại Đăng nhập',
                      variant: AppButtonVariant.text,
                      isFullWidth: true,
                      onPressed: () => context.go(
                        AppRoutes.authPath(
                          mode: 'login',
                          email: widget.email.trim(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

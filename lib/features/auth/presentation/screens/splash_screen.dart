import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/widgets.dart';

/// Màn hình chờ ngắn khi khởi tạo trạng thái phiên làm việc.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: AppRadius.borderLarge,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 36,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'SpendWise',
                  style: theme.textTheme.headlineLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                const AppLoading(
                  message: 'Đang chuẩn bị không gian tài chính...',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

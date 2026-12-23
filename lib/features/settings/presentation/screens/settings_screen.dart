import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/platform_utils.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/presentation/widgets/account_sync_card.dart';

final categoriesCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.categoriesDao.watchAll().map((list) => list.length);
});

/// Màn hình Cài đặt với nút chuyển Light/Dark/System và liên kết Widget Gallery.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final notifier = ref.read(themeModeProvider.notifier);
    final categoriesCount = ref.watch(categoriesCountProvider);
    final semantic = AppSemanticColors.of(context);
    final isEnvConfigured = AppConfig.isConfigured;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveBreakpoints.maxFormWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppSectionHeader(
                title: 'Giao diện & Hiển thị',
                subtitle: 'Đồng bộ theo MASTER.md (Light / Dark / System)',
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chế độ màu',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded),
                          label: Text('Hệ thống'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded),
                          label: Text('Sáng'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded),
                          label: Text('Tối'),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selection) {
                        if (selection.isNotEmpty) {
                          notifier.setThemeMode(selection.first);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(
                title: 'Quản lý Dữ liệu',
                subtitle: 'Ví tiền và danh mục thu/chi dùng chung toàn ứng dụng',
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.interactive,
                onTap: () => context.push(AppRoutes.aiAssistantPath()),
                child: Row(
                  children: [
                    const CategoryIcon(
                      icon: Icons.auto_awesome_rounded,
                      colorIndex: 7,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Trợ lý AI & Nhập thông minh',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Nhập giao dịch tiếng Việt đa khoản, hỏi đáp & phân tích chi tiêu',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.interactive,
                onTap: () => context.push(AppRoutes.wallets),
                child: Row(
                  children: [
                    const CategoryIcon(
                      icon: Icons.account_balance_wallet_rounded,
                      colorIndex: 1,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quản lý ví',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tiền mặt, ngân hàng, ví điện tử và tổng tài sản',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.interactive,
                onTap: () => context.push(AppRoutes.categories),
                child: Row(
                  children: [
                    const CategoryIcon(
                      icon: Icons.category_rounded,
                      colorIndex: 0,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Danh mục thu/chi',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tùy chỉnh danh mục, biểu tượng và màu sắc',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.interactive,
                onTap: () => context.push(AppRoutes.splitBills),
                child: Row(
                  children: [
                    const CategoryIcon(
                      icon: Icons.groups_rounded,
                      colorIndex: 4,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chia tiền nhóm',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tạo hóa đơn, chia đều và theo dõi ai đã trả',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.interactive,
                onTap: () => context.push(AppRoutes.exportData),
                child: Row(
                  children: [
                    const CategoryIcon(
                      icon: Icons.file_download_outlined,
                      colorIndex: 6,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Xuất báo cáo giao dịch',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tải báo cáo HTML trực quan (in PDF) hoặc tệp CSV cho Excel',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(
                title: 'Công cụ Phát triển',
                subtitle: 'Kiểm tra trực quan toàn bộ Shared Widgets',
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.interactive,
                onTap: () => context.push(AppRoutes.devGallery),
                child: Row(
                  children: [
                    const CategoryIcon(
                      icon: Icons.widgets_rounded,
                      colorIndex: 6,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Widget Gallery',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Xem toàn bộ biến thể và trạng thái theo MASTER.md',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.tinted,
                child: Row(
                  children: [
                    const Icon(Icons.devices_rounded),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        PlatformUtils.isWeb
                            ? 'Đang chạy trên Web — tính năng phần cứng sử dụng fallback an toàn.'
                            : 'Đang chạy trên thiết bị di động native.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.tinted,
                child: Row(
                  children: [
                    const Icon(Icons.storage_rounded),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: categoriesCount.when(
                        data: (count) => Text(
                          'Cơ sở dữ liệu cục bộ sẵn sàng ($count danh mục).',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        loading: () => Text(
                          'Đang khởi tạo cơ sở dữ liệu cục bộ...',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        error: (_, _) => Text(
                          'Không thể đọc cơ sở dữ liệu cục bộ.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                variant: AppCardVariant.tinted,
                child: Row(
                  children: [
                    Icon(
                      isEnvConfigured
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_off_rounded,
                      color: isEnvConfigured
                          ? semantic.success
                          : semantic.warning,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEnvConfigured
                                ? 'Biến môi trường: Đã cấu hình'
                                : 'Biến môi trường: Chưa cấu hình',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Supabase: ${AppConfig.isSupabaseConfigured ? 'Sẵn sàng' : 'Chưa cấu hình'} • '
                            'Gemini AI: ${AppConfig.isGeminiConfigured ? 'Sẵn sàng' : 'Chưa cấu hình'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppSectionHeader(
                title: 'Tài khoản & Đồng bộ',
                subtitle: 'Đăng nhập, chế độ Guest và đồng bộ đám mây Supabase',
              ),
              const SizedBox(height: AppSpacing.md),
              const AccountSyncCard(),
            ],
          ),
        ),
      ),
    );
  }
}

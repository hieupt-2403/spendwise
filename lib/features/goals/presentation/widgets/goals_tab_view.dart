import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../providers/goal_providers.dart';
import 'goal_card.dart';
import 'goal_form_sheet.dart';

/// Phân mục Mục tiêu tiết kiệm trong tab `/budgets`.
class GoalsTabView extends ConsumerWidget {
  const GoalsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsProvider);

    return goalsAsync.when(
      loading: () => const AppLoading(
        variant: AppLoadingVariant.inline,
        message: 'Đang tải mục tiêu...',
      ),
      error: (_, _) => AppErrorView(
        title: 'Không thể tải mục tiêu',
        message: 'Đã xảy ra lỗi khi đọc dữ liệu cục bộ.',
        onRetry: () => ref.invalidate(goalsProvider),
      ),
      data: (goals) {
        if (goals.isEmpty) {
          return AppEmptyState(
            icon: Icons.savings_outlined,
            title: 'Chưa có mục tiêu tiết kiệm',
            description:
                'Đặt mục tiêu mua sắm, du lịch hoặc quỹ dự phòng và theo dõi tiến độ tích lũy.',
            actionLabel: 'Tạo mục tiêu',
            onAction: () => GoalFormSheet.show(context),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 96),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide =
                  !ResponsiveBreakpoints.isMobile(constraints.maxWidth);
              if (!isWide) {
                return Column(
                  children: [
                    for (final goal in goals) ...[
                      GoalCard(
                        goal: goal,
                        onTap: () => context.push(
                          AppRoutes.goalDetailPath(goal.id),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                );
              }

              final itemWidth = (constraints.maxWidth - AppSpacing.md) / 2;
              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final goal in goals)
                    SizedBox(
                      width: itemWidth,
                      child: GoalCard(
                        goal: goal,
                        onTap: () => context.push(
                          AppRoutes.goalDetailPath(goal.id),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

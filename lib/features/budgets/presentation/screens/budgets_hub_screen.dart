import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../goals/presentation/widgets/goal_form_sheet.dart';
import '../../../goals/presentation/widgets/goals_tab_view.dart';
import '../providers/budget_providers.dart';
import '../widgets/budget_form_sheet.dart';
import '../widgets/budgets_tab_view.dart';

enum _BudgetsHubSection {
  budgets,
  goals,
}

/// Tab Ngân sách (`/budgets`) gồm 2 phân mục: Ngân sách hàng tháng & Mục tiêu tiết kiệm.
class BudgetsHubScreen extends ConsumerStatefulWidget {
  const BudgetsHubScreen({super.key});

  @override
  ConsumerState<BudgetsHubScreen> createState() => _BudgetsHubScreenState();
}

class _BudgetsHubScreenState extends ConsumerState<BudgetsHubScreen> {
  _BudgetsHubSection _section = _BudgetsHubSection.budgets;

  @override
  Widget build(BuildContext context) {
    final isBudgets = _section == _BudgetsHubSection.budgets;
    final selectedMonth = ref.watch(selectedBudgetMonthProvider);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<_BudgetsHubSection>(
              segments: const [
                ButtonSegment(
                  value: _BudgetsHubSection.budgets,
                  label: Text('Ngân sách'),
                  icon: Icon(Icons.account_balance_wallet_outlined),
                ),
                ButtonSegment(
                  value: _BudgetsHubSection.goals,
                  label: Text('Mục tiêu'),
                  icon: Icon(Icons.savings_outlined),
                ),
              ],
              selected: {_section},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  setState(() => _section = selection.first);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: isBudgets
                  ? const BudgetsTabView()
                  : const GoalsTabView(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (isBudgets) {
            BudgetFormSheet.show(context, month: selectedMonth);
          } else {
            GoalFormSheet.show(context);
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(isBudgets ? 'Tạo ngân sách' : 'Tạo mục tiêu'),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/widgets.dart';

/// Màn hình khung placeholder cho các tab đang phát triển.
class HomePlaceholderScreen extends StatelessWidget {
  const HomePlaceholderScreen({
    super.key,
    required this.featureTitle,
    required this.icon,
    this.description = 'Tính năng này đang được nhóm SpendWise xây dựng.',
  });

  final String featureTitle;
  final IconData icon;
  final String description;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: icon,
      title: '$featureTitle — Đang phát triển',
      description: description,
      variant: AppEmptyStateVariant.page,
    );
  }
}

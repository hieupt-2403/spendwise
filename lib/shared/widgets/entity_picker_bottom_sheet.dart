import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import 'app_button.dart';
import 'app_empty_state.dart';

/// Tùy chọn hiển thị trong [EntityPickerBottomSheet].
class EntityPickerOption<T> {
  const EntityPickerOption({
    required this.value,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailingText,
    this.trailingColor,
    this.badgeText,
  });

  final T value;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final String? trailingText;
  final Color? trailingColor;
  final String? badgeText;
}

/// Bottom sheet chọn 1 hoặc nhiều mục (ví, danh mục) dùng chung cho `011` và `021`.
class EntityPickerBottomSheet<T> extends StatefulWidget {
  const EntityPickerBottomSheet({
    super.key,
    required this.title,
    required this.options,
    this.selectedValues = const {},
    this.multiSelect = false,
    this.emptyTitle = 'Không có dữ liệu',
    this.emptyDescription = 'Hiện chưa có mục nào để lựa chọn.',
    this.confirmLabel = 'Xác nhận',
  });

  final String title;
  final List<EntityPickerOption<T>> options;
  final Set<T> selectedValues;
  final bool multiSelect;
  final String emptyTitle;
  final String emptyDescription;
  final String confirmLabel;

  /// Hiển thị bottom sheet chọn **1** mục.
  static Future<T?> showSingle<T>({
    required BuildContext context,
    required String title,
    required List<EntityPickerOption<T>> options,
    T? selectedValue,
    String emptyTitle = 'Không có dữ liệu',
    String emptyDescription = 'Hiện chưa có mục nào để lựa chọn.',
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => EntityPickerBottomSheet<T>(
        title: title,
        options: options,
        selectedValues: selectedValue == null ? const {} : {selectedValue},
        multiSelect: false,
        emptyTitle: emptyTitle,
        emptyDescription: emptyDescription,
      ),
    );
  }

  /// Hiển thị bottom sheet chọn **nhiều** mục.
  static Future<Set<T>?> showMultiple<T>({
    required BuildContext context,
    required String title,
    required List<EntityPickerOption<T>> options,
    Set<T> selectedValues = const {},
    String emptyTitle = 'Không có dữ liệu',
    String emptyDescription = 'Hiện chưa có mục nào để lựa chọn.',
    String confirmLabel = 'Áp dụng',
  }) {
    return showModalBottomSheet<Set<T>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => EntityPickerBottomSheet<T>(
        title: title,
        options: options,
        selectedValues: selectedValues,
        multiSelect: true,
        emptyTitle: emptyTitle,
        emptyDescription: emptyDescription,
        confirmLabel: confirmLabel,
      ),
    );
  }

  @override
  State<EntityPickerBottomSheet<T>> createState() =>
      _EntityPickerBottomSheetState<T>();
}

class _EntityPickerBottomSheetState<T>
    extends State<EntityPickerBottomSheet<T>> {
  late Set<T> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<T>.from(widget.selectedValues);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (widget.multiSelect && _selected.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _selected.clear()),
                    child: const Text('Bỏ chọn'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (widget.options.isEmpty)
              Flexible(
                child: AppEmptyState(
                  icon: Icons.inbox_outlined,
                  title: widget.emptyTitle,
                  description: widget.emptyDescription,
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.options.length,
                  separatorBuilder: (_, _) => const SizedBox(
                    height: AppSpacing.xs,
                  ),
                  itemBuilder: (context, index) {
                    final option = widget.options[index];
                    final isSelected = _selected.contains(option.value);

                    return Material(
                      color: isSelected
                          ? colorScheme.primary.withValues(alpha: 0.08)
                          : Colors.transparent,
                      borderRadius: AppRadius.borderMedium,
                      child: ListTile(
                        minTileHeight: AppSpacing.minTouchTarget,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.borderMedium,
                        ),
                        leading: option.leading,
                        title: Wrap(
                          spacing: AppSpacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              option.title,
                              style: theme.textTheme.titleMedium,
                            ),
                            if (option.badgeText != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: AppRadius.borderSmall,
                                ),
                                child: Text(
                                  option.badgeText!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: option.subtitle != null
                            ? Text(
                                option.subtitle!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              )
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (option.trailingText != null) ...[
                              Text(
                                option.trailingText!,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: option.trailingColor ??
                                      colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                            ],
                            if (widget.multiSelect)
                              Checkbox(
                                value: isSelected,
                                onChanged: (_) => _toggle(option.value),
                              )
                            else if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: colorScheme.primary,
                              ),
                          ],
                        ),
                        onTap: () {
                          if (widget.multiSelect) {
                            _toggle(option.value);
                          } else {
                            Navigator.of(context).pop(option.value);
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
            if (widget.multiSelect && widget.options.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: '${widget.confirmLabel} (${_selected.length})',
                isFullWidth: true,
                onPressed: () => Navigator.of(context).pop(_selected),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _toggle(T value) {
    setState(() {
      if (_selected.contains(value)) {
        _selected.remove(value);
      } else {
        _selected.add(value);
      }
    });
  }
}

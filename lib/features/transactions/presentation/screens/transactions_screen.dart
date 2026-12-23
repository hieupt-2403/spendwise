import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../domain/transaction_filter.dart';
import '../../domain/transaction_model.dart';
import '../providers/transaction_providers.dart';
import '../widgets/transaction_day_header.dart';
import '../widgets/transaction_filter_sheet.dart';

/// Tab Giao dịch — tìm kiếm không dấu, lọc đa điều kiện, nhóm theo ngày và phân trang `30` mục/lần.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      ref.read(pagedTransactionsProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(TransactionConstraints.searchDebounce, () {
      if (!mounted) return;
      ref.read(transactionFilterProvider.notifier).setKeyword(value);
    });
  }

  void _clearAllFilters() {
    _debounceTimer?.cancel();
    _searchController.clear();
    ref.read(transactionFilterProvider.notifier).clearAll();
  }

  Future<void> _openFilterSheet() async {
    final current = ref.read(transactionFilterProvider);
    final updated = await TransactionFilterSheet.show(
      context,
      initialFilter: current,
    );
    if (updated != null && mounted) {
      ref.read(transactionFilterProvider.notifier).setFilter(updated);
    }
  }

  List<ActiveFilterChipItem> _buildChips(
    TransactionFilter filter,
    Map<String, dynamic> walletsMap,
    Map<String, dynamic> categoriesMap,
  ) {
    final notifier = ref.read(transactionFilterProvider.notifier);
    final items = <ActiveFilterChipItem>[];

    if (filter.hasDateFilter) {
      final label = filter.datePreset == DateRangePreset.custom
          ? '${filter.startDate == null ? '...' : DateFormatter.formatShortDate(filter.startDate!)} - ${filter.endDate == null ? '...' : DateFormatter.formatShortDate(filter.endDate!)}'
          : filter.datePreset.label;
      items.add(
        ActiveFilterChipItem(
          label: label,
          onRemove: () => notifier.setFilter(
            filter.copyWith(
              datePreset: DateRangePreset.all,
              clearStartDate: true,
              clearEndDate: true,
            ),
          ),
        ),
      );
    }

    for (final type in filter.types) {
      items.add(
        ActiveFilterChipItem(
          label: type.label,
          onRemove: () {
            final next = Set<TransactionType>.from(filter.types)..remove(type);
            notifier.setFilter(filter.copyWith(types: next));
          },
        ),
      );
    }

    for (final walletId in filter.walletIds) {
      final name = walletsMap[walletId]?.wallet.name ?? 'Ví';
      items.add(
        ActiveFilterChipItem(
          label: name,
          onRemove: () {
            final next = Set<String>.from(filter.walletIds)..remove(walletId);
            notifier.setFilter(filter.copyWith(walletIds: next));
          },
        ),
      );
    }

    for (final categoryId in filter.categoryIds) {
      final name = categoriesMap[categoryId]?.name ?? 'Danh mục';
      items.add(
        ActiveFilterChipItem(
          label: name,
          onRemove: () {
            final next = Set<String>.from(filter.categoryIds)
              ..remove(categoryId);
            notifier.setFilter(filter.copyWith(categoryIds: next));
          },
        ),
      );
    }

    if (filter.hasAmountFilter) {
      final minLabel = filter.minAmount == null
          ? '0'
          : CurrencyFormatter.formatVnd(filter.minAmount!, showSymbol: false);
      final maxLabel = filter.maxAmount == null
          ? '∞'
          : CurrencyFormatter.formatVnd(filter.maxAmount!, showSymbol: false);
      items.add(
        ActiveFilterChipItem(
          label: '$minLabel - $maxLabel ₫',
          onRemove: () => notifier.setFilter(
            filter.copyWith(clearMinAmount: true, clearMaxAmount: true),
          ),
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(transactionFilterProvider);
    final pagedAsync = ref.watch(pagedTransactionsProvider);
    final groupedAsync = ref.watch(groupedTransactionsProvider);
    final walletsMap = ref.watch(allWalletsMapProvider).value ?? const {};
    final categoriesMap = ref.watch(allCategoriesMapProvider).value ?? const {};

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final chips = _buildChips(filter, walletsMap, categoriesMap);

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Tìm theo ghi chú, danh mục...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isNotEmpty || filter.hasKeyword
                          ? IconButton(
                              tooltip: 'Xóa từ khóa',
                              onPressed: () {
                                _debounceTimer?.cancel();
                                _searchController.clear();
                                ref
                                    .read(transactionFilterProvider.notifier)
                                    .setKeyword('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push(AppRoutes.aiAssistantPath(tab: 'nlp')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.minTouchTarget),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('Nhập AI'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Badge(
                  isLabelVisible: filter.activeFilterCount > 0,
                  label: Text('${filter.activeFilterCount}'),
                  child: IconButton.outlined(
                    tooltip: 'Bộ lọc',
                    onPressed: _openFilterSheet,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
              ],
            ),
          ),
          if (chips.isNotEmpty)
            FilterChipBar(
              items: chips,
              onClearAll: _clearAllFilters,
            ),
          Expanded(
            child: pagedAsync.when(
              loading: () => const AppLoading(message: 'Đang tải giao dịch...'),
              error: (error, _) => AppErrorView(
                title: 'Không tải được giao dịch',
                message: error.toString(),
                onRetry: () =>
                    ref.read(pagedTransactionsProvider.notifier).refresh(),
              ),
              data: (pageState) {
                final groups = groupedAsync.value ?? const [];
                if (pageState.items.isEmpty) {
                  if (!filter.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'Không có kết quả phù hợp',
                      description:
                          'Thử thay đổi từ khóa tìm kiếm hoặc gỡ bớt bộ lọc đang áp dụng.',
                      actionLabel: 'Xóa bộ lọc',
                      onAction: _clearAllFilters,
                    );
                  }
                  return AppEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Chưa có giao dịch',
                    description:
                        'Ghi lại khoản thu, chi hoặc chuyển khoản đầu tiên để bắt đầu theo dõi tài chính.',
                    actionLabel: 'Thêm giao dịch',
                    onAction: () =>
                        context.push(AppRoutes.transactionNewPath()),
                  );
                }

                return Column(
                  children: [
                    if (!filter.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.4),
                        child: Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.xs,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text(
                              '${pageState.totalCount} giao dịch',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              'Thu: ${CurrencyFormatter.formatVnd(pageState.summary.totalIncome, signMode: AmountSignMode.income)}',
                              style: AppTypography.tabular(
                                (theme.textTheme.labelMedium ??
                                        const TextStyle())
                                    .copyWith(color: semantic.income),
                              ),
                            ),
                            Text(
                              'Chi: ${CurrencyFormatter.formatVnd(pageState.summary.totalExpense, signMode: AmountSignMode.expense)}',
                              style: AppTypography.tabular(
                                (theme.textTheme.labelMedium ??
                                        const TextStyle())
                                    .copyWith(color: semantic.expense),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => ref
                            .read(pagedTransactionsProvider.notifier)
                            .refresh(),
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: groups.length +
                              (pageState.hasMore || pageState.isLoadingMore
                                  ? 1
                                  : 0),
                          itemBuilder: (context, groupIndex) {
                            if (groupIndex == groups.length) {
                              return const Padding(
                                padding: EdgeInsets.all(AppSpacing.md),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final group = groups[groupIndex];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TransactionDayHeader(
                                  day: group.day,
                                  totalIncome: group.totalIncome,
                                  totalExpense: group.totalExpense,
                                ),
                                for (final tx in group.transactions)
                                  _buildTile(
                                    context: context,
                                    tx: tx,
                                    walletsMap: walletsMap,
                                    categoriesMap: categoriesMap,
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.transactionNewPath()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm'),
      ),
    );
  }

  Widget _buildTile({
    required BuildContext context,
    required TransactionModel tx,
    required Map<String, dynamic> walletsMap,
    required Map<String, dynamic> categoriesMap,
  }) {
    final kind = switch (tx.type) {
      TransactionType.income => TransactionKind.income,
      TransactionType.expense => TransactionKind.expense,
      TransactionType.transfer => TransactionKind.transfer,
    };

    String title;
    IconData icon;
    int colorIndex;

    if (tx.type == TransactionType.transfer) {
      final fromName = walletsMap[tx.walletId]?.wallet.name ?? 'Ví nguồn';
      final toName = walletsMap[tx.toWalletId]?.wallet.name ?? 'Ví đích';
      title = '$fromName → $toName';
      icon = Icons.swap_horiz_rounded;
      colorIndex = 9;
    } else {
      final cat = categoriesMap[tx.categoryId];
      title = cat?.name ?? 'Khác';
      icon = AppIconRegistry.resolve(cat?.iconKey ?? 'category');
      colorIndex = ColorPicker.indexOfHex(cat?.colorHex ?? '#475569');
    }

    return TransactionTile(
      title: title,
      amount: tx.amount,
      kind: kind,
      date: tx.occurredAt.toLocal(),
      categoryIcon: icon,
      categoryColorIndex: colorIndex,
      note: tx.note,
      onTap: () => context.push(AppRoutes.transactionDetailPath(tx.id)),
    );
  }
}

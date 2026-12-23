import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/file_export_service.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/layout/responsive_breakpoints.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../categories/presentation/providers/category_providers.dart';
import '../../../transactions/domain/transaction_filter.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../../wallets/presentation/providers/wallet_providers.dart';
import '../../domain/transaction_csv_builder.dart';
import '../../domain/transaction_html_report_builder.dart';

enum _ExportFormat {
  htmlReport,
  csvTable,
}

/// Màn hình xuất dữ liệu giao dịch (`/export`):
/// - Báo cáo HTML trực quan (mở bằng trình duyệt, in thẳng ra PDF)
/// - File CSV chuẩn UTF-8 BOM (mở bằng Excel / Google Sheets)
class ExportDataScreen extends ConsumerStatefulWidget {
  const ExportDataScreen({super.key});

  @override
  ConsumerState<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends ConsumerState<ExportDataScreen> {
  _ExportFormat? _exportingFormat;

  Future<void> _export(_ExportFormat format) async {
    if (_exportingFormat != null) return;
    setState(() => _exportingFormat = format);

    try {
      final transactions = await ref.read(
        transactionsProvider(TransactionFilter.empty).future,
      );
      final walletsMap = ref.read(allWalletsMapProvider).value ?? const {};
      final categoriesMap =
          ref.read(allCategoriesMapProvider).value ?? const {};

      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final isHtml = format == _ExportFormat.htmlReport;
      final fileName = isHtml
          ? 'spendwise_report_$stamp.html'
          : 'spendwise_transactions_$stamp.csv';
      final bytes = isHtml
          ? TransactionHtmlReportBuilder.buildUtf8Bytes(
              transactions: transactions,
              walletsById: walletsMap,
              categoriesById: categoriesMap,
            )
          : TransactionCsvBuilder.buildUtf8Bytes(
              transactions: transactions,
              walletsById: walletsMap,
              categoriesById: categoriesMap,
            );

      final result =
          await ref.read(fileExportServiceProvider).saveFile(bytes, fileName);

      if (!mounted) return;
      result.when(
        success: (path) {
          final isDownload = path.startsWith('download:');
          AppSnackbar.show(
            context,
            message: isDownload
                ? 'Đã tải xuống tệp $fileName (${transactions.length} giao dịch).'
                : 'Đã lưu tệp thành công: $path',
            type: AppSnackbarType.success,
          );
        },
        failure: (error) {
          AppSnackbar.show(
            context,
            message: error.message,
            type: AppSnackbarType.error,
          );
        },
      );
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Không thể xuất dữ liệu. Vui lòng thử lại.',
          type: AppSnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _exportingFormat = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transactionsAsync =
        ref.watch(transactionsProvider(TransactionFilter.empty));

    return Scaffold(
      appBar: AppBar(title: const Text('Xuất báo cáo giao dịch')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveBreakpoints.maxFormWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: transactionsAsync.when(
              loading: () =>
                  const AppLoading(variant: AppLoadingVariant.inline),
              error: (_, _) => AppErrorView(
                title: 'Không thể đọc giao dịch',
                message: 'Đã xảy ra lỗi khi tải dữ liệu cục bộ.',
                onRetry: () =>
                    ref.invalidate(transactionsProvider(TransactionFilter.empty)),
              ),
              data: (items) {
                final hasItems = items.isNotEmpty;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const CategoryIcon(
                            icon: Icons.description_outlined,
                            colorIndex: 6,
                            size: CategoryIconSize.large,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Báo cáo trực quan (HTML / In PDF)',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Tải về tệp báo cáo có thẻ tổng kết Thu / Chi / Chênh lệch, '
                            'bảng giao dịch đầy đủ màu sắc và nút "In / Lưu PDF". '
                            'Hiện có ${items.length} giao dịch.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppButton(
                            label: 'Tải báo cáo HTML (${items.length} giao dịch)',
                            icon: Icons.download_rounded,
                            isLoading:
                                _exportingFormat == _ExportFormat.htmlReport,
                            onPressed: (!hasItems || _exportingFormat != null)
                                ? null
                                : () => _export(_ExportFormat.htmlReport),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      variant: AppCardVariant.tinted,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Bảng dữ liệu CSV (Excel / Sheets)',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tải về tệp .csv chuẩn UTF-8 BOM để mở hoặc xử lý bằng Excel.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppButton(
                            label: 'Tải tệp CSV',
                            icon: Icons.table_chart_outlined,
                            variant: AppButtonVariant.secondary,
                            isLoading:
                                _exportingFormat == _ExportFormat.csvTable,
                            onPressed: (!hasItems || _exportingFormat != null)
                                ? null
                                : () => _export(_ExportFormat.csvTable),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

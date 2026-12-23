import 'package:equatable/equatable.dart';

import '../../transactions/domain/transaction_model.dart';

/// Lát dữ liệu chuẩn hóa cho biểu đồ tròn cơ cấu Chi/Thu (`020`).
class CategoryPieSlice extends Equatable {
  const CategoryPieSlice({
    required this.id,
    required this.label,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
    this.colorHex,
    required this.paletteIndex,
    this.iconKey,
    this.isOtherGroup = false,
  });

  static const String otherGroupId = '__other_group__';
  static const int otherPaletteIndex = 11; // cat12 (Slate)

  final String id;
  final String label;
  final int amount;
  final double percentage;
  final int transactionCount;
  final String? colorHex;
  final int paletteIndex;
  final String? iconKey;
  final bool isOtherGroup;

  @override
  List<Object?> get props => [
        id,
        label,
        amount,
        percentage,
        transactionCount,
        colorHex,
        paletteIndex,
        iconKey,
        isOtherGroup,
      ];
}

/// Tập dữ liệu biểu đồ tròn (lát vẽ trên Pie + chú giải đầy đủ).
class CategoryPieData extends Equatable {
  const CategoryPieData({
    required this.type,
    required this.totalAmount,
    required this.chartSlices,
    required this.legendItems,
  });

  final TransactionType type;
  final int totalAmount;
  final List<CategoryPieSlice> chartSlices;
  final List<CategoryPieSlice> legendItems;

  bool get isEmpty => totalAmount <= 0 || legendItems.isEmpty;

  @override
  List<Object?> get props => [type, totalAmount, chartSlices, legendItems];
}

/// Một mốc thời gian liên tục (đã điền `0` cho kỳ trống) trên Bar/Line chart.
class ChartSeriesPoint extends Equatable {
  const ChartSeriesPoint({
    required this.periodStart,
    required this.axisLabel,
    required this.tooltipLabel,
    required this.income,
    required this.expense,
    this.showAxisLabel = true,
  });

  final DateTime periodStart;
  final String axisLabel;
  final String tooltipLabel;
  final int income;
  final int expense;
  final bool showAxisLabel;

  @override
  List<Object?> get props => [
        periodStart,
        axisLabel,
        tooltipLabel,
        income,
        expense,
        showAxisLabel,
      ];
}

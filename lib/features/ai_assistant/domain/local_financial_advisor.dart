import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/vietnamese_text_normalizer.dart';
import '../../transactions/domain/transaction_model.dart';
import 'financial_context_snapshot.dart';
import 'spending_insight_report.dart';

/// Bộ tư vấn tài chính cục bộ (offline / no-key) dựa trên dữ liệu thật trong [FinancialContextSnapshot].
class LocalFinancialAdvisor {
  const LocalFinancialAdvisor();

  /// Trả lời câu hỏi người dùng bằng tiếng Việt từ các chỉ số thật trong [snapshot].
  String replyToQuestion(String question, FinancialContextSnapshot snapshot) {
    final norm = normalizeVietnamese(question);

    if (_hasAny(norm, const [
      'ngan sach',
      'han muc',
      'vuot',
      'canh bao',
      'budget',
    ])) {
      return _answerBudgets(snapshot);
    }

    if (_hasAny(norm, const [
      'muc tieu',
      'tich luy',
      'de danh',
      'goal',
    ])) {
      return _answerGoals(snapshot);
    }

    if (_hasAny(norm, const [
      'goi y',
      'cat giam',
      'tiet kiem',
      'toi uu',
      'loi khuyen',
      'nen lam gi',
    ])) {
      return _answerSavingsAdvice(snapshot);
    }

    if (_hasAny(norm, const [
      'nhieu nhat',
      'cao nhat',
      'danh muc',
      'vao dau',
      'chi gi',
      'top',
      'khoan lon',
    ])) {
      return _answerTopSpending(snapshot);
    }

    if (_hasAny(norm, const [
      'tai san',
      'so du',
      'vi',
      'tong tien',
      'con bao nhieu',
    ])) {
      return _answerAssetsAndWallets(snapshot);
    }

    if (_hasAny(norm, const [
      'thang nay',
      'tong chi',
      'tong thu',
      'thu chi',
      'thang truoc',
      'so sanh',
      'chenh lech',
    ])) {
      return _answerMonthlySummary(snapshot);
    }

    return _answerOverview(snapshot);
  }

  /// Dựng báo cáo phân tích thói quen chi tiêu định lượng từ [snapshot].
  SpendingInsightReport buildLocalInsights(
    FinancialContextSnapshot snapshot, {
    String? noticeMessage,
    DateTime? now,
  }) {
    final highlights = <String>[];
    final warnings = <String>[];
    final recommendations = <String>[];

    highlights.add(
      'Tổng thu tháng này đạt ${CurrencyFormatter.formatVnd(snapshot.monthIncome)}, tổng chi ${CurrencyFormatter.formatVnd(snapshot.monthExpense)} (chênh lệch ${CurrencyFormatter.formatVnd(snapshot.netCashFlow, signMode: AmountSignMode.auto)}).',
    );

    if (snapshot.topExpenseCategories.isNotEmpty) {
      final top = snapshot.topExpenseCategories.first;
      highlights.add(
        'Danh mục chi nhiều nhất là ${top.categoryName} (${CurrencyFormatter.formatVnd(top.totalAmount)}, chiếm ${top.percentage.toStringAsFixed(1)}% tổng chi).',
      );
    }

    final changePct = snapshot.expenseChangePercent;
    if (changePct != null) {
      final deltaAbs = CurrencyFormatter.formatVnd(
        snapshot.expenseDeltaVsPreviousMonth.abs(),
      );
      if (snapshot.expenseDeltaVsPreviousMonth > 0) {
        highlights.add(
          'Chi tiêu tăng ${changePct.toStringAsFixed(1)}% ($deltaAbs) so với tháng trước.',
        );
      } else if (snapshot.expenseDeltaVsPreviousMonth < 0) {
        highlights.add(
          'Chi tiêu giảm ${changePct.abs().toStringAsFixed(1)}% ($deltaAbs) so với tháng trước.',
        );
      } else {
        highlights.add('Mức chi tiêu hiện đang ngang bằng tháng trước.');
      }
    }

    final negativeWallets =
        snapshot.wallets.where((w) => w.currentBalance < 0).toList();
    for (final w in negativeWallets) {
      warnings.add(
        'Ví "${w.name}" đang âm ${CurrencyFormatter.formatVnd(w.currentBalance.abs())}.',
      );
    }

    final exceededBudgets =
        snapshot.budgets.where((b) => b.isExceeded).toList();
    final nearLimitBudgets =
        snapshot.budgets.where((b) => b.isWarning).toList();

    for (final b in exceededBudgets) {
      final over = CurrencyFormatter.formatVnd(b.spentAmount - b.limitAmount);
      warnings.add(
        'Ngân sách ${b.categoryName} đã vượt $over (${b.percentage.toStringAsFixed(0)}%).',
      );
    }
    for (final b in nearLimitBudgets) {
      warnings.add(
        'Ngân sách ${b.categoryName} đã chạm ${b.percentage.toStringAsFixed(0)}%, còn lại ${CurrencyFormatter.formatVnd(b.remainingAmount)}.',
      );
    }

    if (snapshot.monthExpense > snapshot.monthIncome &&
        (snapshot.monthIncome > 0 || snapshot.monthExpense > 0)) {
      final deficit = CurrencyFormatter.formatVnd(
        snapshot.monthExpense - snapshot.monthIncome,
      );
      warnings.add(
        'Chi tiêu tháng này đang vượt thu nhập $deficit.',
      );
    }

    if (changePct != null && changePct >= 15) {
      warnings.add(
        'Tốc độ chi tăng ${changePct.toStringAsFixed(1)}% so với tháng trước, cần theo dõi sát hơn.',
      );
    }

    // Khuyến nghị cụ thể
    if (exceededBudgets.isNotEmpty) {
      final worst = exceededBudgets.first;
      recommendations.add(
        'Tạm hãm các khoản chi không thiết yếu ở nhóm ${worst.categoryName} đến hết tháng để thu hẹp phần vượt ngân sách.',
      );
    } else if (nearLimitBudgets.isNotEmpty) {
      final b = nearLimitBudgets.first;
      recommendations.add(
        'Giữ chi tiêu nhóm ${b.categoryName} trong hạn mức còn lại ${CurrencyFormatter.formatVnd(b.remainingAmount)} cho phần còn lại của tháng.',
      );
    }

    if (snapshot.topExpenseCategories.isNotEmpty) {
      final top = snapshot.topExpenseCategories.first;
      final suggestCut = _roundToTenThousand((top.totalAmount * 0.15).round());
      if (suggestCut > 0) {
        recommendations.add(
          'Cắt giảm khoảng 15% ở nhóm ${top.categoryName} có thể giúp bạn giữ lại khoảng ${CurrencyFormatter.formatVnd(suggestCut)}/tháng.',
        );
      }
    }

    if (snapshot.goals.isNotEmpty) {
      final activeGoals = snapshot.goals.where((g) => !g.isCompleted).toList();
      if (activeGoals.isNotEmpty) {
        final goal = activeGoals.first;
        recommendations.add(
          'Ưu tiên trích tự động một phần dòng tiền dương cho mục tiêu "${goal.name}" (còn thiếu ${CurrencyFormatter.formatVnd(goal.remainingAmount)}).',
        );
      }
    }

    if (recommendations.isEmpty) {
      recommendations.add(
        'Duy trì ghi chép chi tiêu đều đặn mỗi ngày và thiết lập ngân sách cho 2–3 danh mục chi chính.',
      );
    }

    final savingPotential = _estimateSavingPotential(snapshot);
    final severity = _determineSeverity(
      snapshot: snapshot,
      hasNegativeWallet: negativeWallets.isNotEmpty,
      hasExceededBudget: exceededBudgets.isNotEmpty,
      hasWarningBudget: nearLimitBudgets.isNotEmpty,
    );

    final headline = switch (severity) {
      InsightSeverity.critical =>
        'Cần kiểm soát ngay các khoản chi vượt ngưỡng trong tháng',
      InsightSeverity.warning =>
        'Chi tiêu đang tiệm cận giới hạn an toàn, nên điều chỉnh sớm',
      InsightSeverity.positive =>
        'Dòng tiền tháng này đang ổn định và trong tầm kiểm soát',
    };

    return SpendingInsightReport(
      headline: headline,
      highlights: highlights,
      warnings: warnings,
      recommendations: recommendations,
      savingPotentialVnd: savingPotential,
      severity: severity,
      source: InsightSource.localFallback,
      generatedAt: now ?? snapshot.generatedAt,
      noticeMessage: noticeMessage,
    );
  }

  String _answerBudgets(FinancialContextSnapshot snapshot) {
    if (snapshot.budgets.isEmpty) {
      return 'Bạn chưa thiết lập ngân sách tháng nào. Tổng chi tháng này hiện là ${CurrencyFormatter.formatVnd(snapshot.monthExpense)}. Bạn có thể tạo ngân sách cho nhóm chi lớn nhất để hệ thống cảnh báo ở mốc 80% và 100%.';
    }

    final buffer = StringBuffer(
      'Tiến độ ${snapshot.budgets.length} ngân sách tháng này:\n',
    );
    for (final b in snapshot.budgets) {
      final tag = b.isExceeded
          ? 'Vượt ngưỡng'
          : (b.isWarning ? 'Cảnh báo >=80%' : 'Trong hạn mức');
      buffer.writeln(
        '• ${b.categoryName}: ${CurrencyFormatter.formatVnd(b.spentAmount)} / ${CurrencyFormatter.formatVnd(b.limitAmount)} (${b.percentage.toStringAsFixed(0)}% — $tag)',
      );
    }
    return buffer.toString().trim();
  }

  String _answerGoals(FinancialContextSnapshot snapshot) {
    if (snapshot.goals.isEmpty) {
      return 'Hiện bạn chưa có mục tiêu tiết kiệm nào. Với chênh lệch thu-chi tháng này là ${CurrencyFormatter.formatVnd(snapshot.netCashFlow, signMode: AmountSignMode.auto)}, bạn có thể trích một phần để lập mục tiêu quỹ dự phòng.';
    }

    final buffer = StringBuffer(
      'Tình hình ${snapshot.goals.length} mục tiêu tiết kiệm:\n',
    );
    for (final g in snapshot.goals) {
      final pct = (g.progressRatio * 100).clamp(0, 999).toStringAsFixed(0);
      final status = g.isCompleted
          ? 'Đã hoàn thành'
          : 'Còn thiếu ${CurrencyFormatter.formatVnd(g.remainingAmount)}';
      buffer.writeln(
        '• ${g.name}: ${CurrencyFormatter.formatVnd(g.currentAmount)} / ${CurrencyFormatter.formatVnd(g.targetAmount)} ($pct% — $status)',
      );
    }
    return buffer.toString().trim();
  }

  String _answerSavingsAdvice(FinancialContextSnapshot snapshot) {
    final potential = _estimateSavingPotential(snapshot);
    final buffer = StringBuffer();
    if (potential > 0) {
      buffer.writeln(
        'Dựa trên dữ liệu tháng này, bạn có thể tiết kiệm thêm khoảng ${CurrencyFormatter.formatVnd(potential)} nếu tối ưu các nhóm sau:',
      );
    } else {
      buffer.writeln('Gợi ý tối ưu chi tiêu dựa trên dữ liệu hiện tại:');
    }

    final exceeded = snapshot.budgets.where((b) => b.isExceeded).toList();
    if (exceeded.isNotEmpty) {
      for (final b in exceeded.take(2)) {
        buffer.writeln(
          '• Nhóm ${b.categoryName} đang vượt hạn mức ${CurrencyFormatter.formatVnd(b.spentAmount - b.limitAmount)} — ưu tiên cắt các khoản không gấp.',
        );
      }
    }

    if (snapshot.topExpenseCategories.isNotEmpty) {
      for (final c in snapshot.topExpenseCategories.take(2)) {
        final targetCut = _roundToTenThousand((c.totalAmount * 0.15).round());
        if (targetCut > 0) {
          buffer.writeln(
            '• Giảm 15% chi ở ${c.categoryName} (đang chiếm ${c.percentage.toStringAsFixed(1)}%) để giữ thêm ${CurrencyFormatter.formatVnd(targetCut)}.',
          );
        }
      }
    }

    if (snapshot.topExpenses.isNotEmpty) {
      final biggest = snapshot.topExpenses.first;
      buffer.writeln(
        '• Khoản chi lớn nhất gần đây là ${CurrencyFormatter.formatVnd(biggest.amount)} (${biggest.categoryName}) — cân nhắc chia nhỏ hoặc lên kế hoạch trước cho khoản tương tự.',
      );
    }

    return buffer.toString().trim();
  }

  String _answerTopSpending(FinancialContextSnapshot snapshot) {
    if (snapshot.topExpenseCategories.isEmpty) {
      return 'Tháng này bạn chưa ghi nhận khoản chi tiêu nào nên chưa có xếp hạng danh mục.';
    }

    final top = snapshot.topExpenseCategories.first;
    final buffer = StringBuffer(
      'Danh mục chi nhiều nhất tháng này là ${top.categoryName} với ${CurrencyFormatter.formatVnd(top.totalAmount)} (${top.percentage.toStringAsFixed(1)}% tổng chi, ${top.transactionCount} giao dịch).\n',
    );
    if (snapshot.topExpenseCategories.length > 1) {
      buffer.writeln('Các danh mục tiếp theo:');
      for (final c in snapshot.topExpenseCategories.skip(1).take(3)) {
        buffer.writeln(
          '• ${c.categoryName}: ${CurrencyFormatter.formatVnd(c.totalAmount)} (${c.percentage.toStringAsFixed(1)}%)',
        );
      }
    }
    return buffer.toString().trim();
  }

  String _answerAssetsAndWallets(FinancialContextSnapshot snapshot) {
    final buffer = StringBuffer(
      'Tổng tài sản hiện tại của bạn là ${CurrencyFormatter.formatVnd(snapshot.totalAssets)}',
    );
    if (snapshot.wallets.isEmpty) {
      buffer.write(' (chưa có ví đang hoạt động).');
      return buffer.toString();
    }

    buffer.writeln(' trên ${snapshot.wallets.length} ví đang hoạt động:');
    for (final w in snapshot.wallets) {
      buffer.writeln(
        '• ${w.name} (${w.typeLabel}): ${CurrencyFormatter.formatVnd(w.currentBalance)}',
      );
    }
    return buffer.toString().trim();
  }

  String _answerMonthlySummary(FinancialContextSnapshot snapshot) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Tổng kết tháng này: Thu ${CurrencyFormatter.formatVnd(snapshot.monthIncome)}, Chi ${CurrencyFormatter.formatVnd(snapshot.monthExpense)}, chênh lệch ${CurrencyFormatter.formatVnd(snapshot.netCashFlow, signMode: AmountSignMode.auto)}.',
    );

    final pct = snapshot.expenseChangePercent;
    if (pct != null) {
      final delta = CurrencyFormatter.formatVnd(
        snapshot.expenseDeltaVsPreviousMonth.abs(),
      );
      final direction = snapshot.expenseDeltaVsPreviousMonth >= 0
          ? 'tăng'
          : 'giảm';
      buffer.writeln(
        'So với tháng trước (${CurrencyFormatter.formatVnd(snapshot.previousMonthExpense)}), chi tiêu tháng này $direction ${pct.abs().toStringAsFixed(1)}% ($delta).',
      );
    }

    if (snapshot.topExpenseCategories.isNotEmpty) {
      final top = snapshot.topExpenseCategories.first;
      buffer.writeln(
        'Nhóm chi lớn nhất: ${top.categoryName} (${CurrencyFormatter.formatVnd(top.totalAmount)}).',
      );
    }

    return buffer.toString().trim();
  }

  String _answerOverview(FinancialContextSnapshot snapshot) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Tình hình tài chính hiện tại: Tổng tài sản ${CurrencyFormatter.formatVnd(snapshot.totalAssets)} | Thu tháng này ${CurrencyFormatter.formatVnd(snapshot.monthIncome)} | Chi tháng này ${CurrencyFormatter.formatVnd(snapshot.monthExpense)}.',
    );
    if (snapshot.topExpenseCategories.isNotEmpty) {
      final top = snapshot.topExpenseCategories.first;
      buffer.writeln(
        'Danh mục chi nhiều nhất là ${top.categoryName} (${CurrencyFormatter.formatVnd(top.totalAmount)}).',
      );
    }
    final alertCount = snapshot.warningOrExceededBudgets.length;
    if (alertCount > 0) {
      buffer.writeln(
        'Có $alertCount ngân sách đang ở mức cảnh báo (>= 80%) hoặc vượt hạn mức.',
      );
    }
    buffer.write(
      'Bạn có thể hỏi cụ thể về tổng chi, danh mục cao nhất, ngân sách hoặc gợi ý tiết kiệm.',
    );
    return buffer.toString().trim();
  }

  int _estimateSavingPotential(FinancialContextSnapshot snapshot) {
    var rawPotential = 0;

    for (final b in snapshot.budgets) {
      if (b.isExceeded) {
        rawPotential += b.spentAmount - b.limitAmount;
      }
    }

    for (final c in snapshot.topExpenseCategories.take(2)) {
      rawPotential += (c.totalAmount * 0.15).round();
    }

    if (rawPotential <= 0) return 0;
    final rounded = _roundToTenThousand(rawPotential);
    return rounded.clamp(0, TransactionConstraints.maxAmount);
  }

  int _roundToTenThousand(int amount) {
    if (amount <= 0) return 0;
    if (amount < 10000) return amount;
    return ((amount + 5000) ~/ 10000) * 10000;
  }

  InsightSeverity _determineSeverity({
    required FinancialContextSnapshot snapshot,
    required bool hasNegativeWallet,
    required bool hasExceededBudget,
    required bool hasWarningBudget,
  }) {
    final overspendCritical = snapshot.monthIncome > 0 &&
        snapshot.monthExpense > (snapshot.monthIncome * 1.1).round();
    if (hasExceededBudget || hasNegativeWallet || overspendCritical) {
      return InsightSeverity.critical;
    }

    final pct = snapshot.expenseChangePercent;
    final expenseSpike = pct != null && pct >= 15.0;
    final deficit =
        snapshot.monthExpense > snapshot.monthIncome && snapshot.monthExpense > 0;
    if (hasWarningBudget || expenseSpike || deficit) {
      return InsightSeverity.warning;
    }

    return InsightSeverity.positive;
  }

  bool _hasAny(String normalizedQuestion, List<String> keywords) {
    for (final kw in keywords) {
      if (normalizedQuestion.contains(kw)) return true;
    }
    return false;
  }
}

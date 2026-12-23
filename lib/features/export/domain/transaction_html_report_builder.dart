import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../categories/domain/category_model.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../wallets/domain/wallet_model.dart';

/// Tạo báo cáo giao dịch HTML trực quan (tự chứa CSS, in ra PDF đẹp bằng Ctrl+P).
abstract final class TransactionHtmlReportBuilder {
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'vi_VN');

  static String buildHtml({
    required List<TransactionModel> transactions,
    required Map<String, WalletWithBalance> walletsById,
    required Map<String, CategoryModel> categoriesById,
    DateTime? generatedAt,
  }) {
    final now = (generatedAt ?? DateTime.now()).toLocal();
    final exportTime = _dateFormat.format(now);

    var totalIncome = 0;
    var totalExpense = 0;
    for (final tx in transactions) {
      if (tx.type == TransactionType.income) {
        totalIncome += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        totalExpense += tx.amount;
      }
    }
    final netCashFlow = totalIncome - totalExpense;
    final netClass = netCashFlow > 0
        ? 'income'
        : (netCashFlow < 0 ? 'expense' : 'neutral');

    final rowsBuffer = StringBuffer();
    for (var i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      final dateStr = _dateFormat.format(tx.occurredAt.toLocal());
      final walletName = walletsById[tx.walletId]?.wallet.name ?? 'Ví đã xóa';

      String badgeClass;
      String detailText;
      String walletText;
      String amountClass;
      String amountText;

      switch (tx.type) {
        case TransactionType.income:
          badgeClass = 'badge-income';
          detailText = categoriesById[tx.categoryId]?.name ?? 'Khác';
          walletText = walletName;
          amountClass = 'income';
          amountText = CurrencyFormatter.formatVnd(
            tx.amount,
            signMode: AmountSignMode.income,
          );
        case TransactionType.expense:
          badgeClass = 'badge-expense';
          detailText = categoriesById[tx.categoryId]?.name ?? 'Khác';
          walletText = walletName;
          amountClass = 'expense';
          amountText = CurrencyFormatter.formatVnd(
            tx.amount,
            signMode: AmountSignMode.expense,
          );
        case TransactionType.transfer:
          badgeClass = 'badge-transfer';
          final toName =
              walletsById[tx.toWalletId]?.wallet.name ?? 'Ví đích';
          detailText = 'Chuyển khoản nội bộ';
          walletText = '$walletName → $toName';
          amountClass = 'transfer';
          amountText = '⇄ ${CurrencyFormatter.formatVnd(tx.amount)}';
      }

      final noteText = (tx.note == null || tx.note!.trim().isEmpty)
          ? '—'
          : tx.note!.trim();

      rowsBuffer.writeln('''
        <tr>
          <td class="col-index">${i + 1}</td>
          <td class="col-date">${_escapeHtml(dateStr)}</td>
          <td><span class="badge $badgeClass">${_escapeHtml(tx.type.label)}</span></td>
          <td class="col-detail">${_escapeHtml(detailText)}</td>
          <td>${_escapeHtml(walletText)}</td>
          <td class="col-note">${_escapeHtml(noteText)}</td>
          <td class="col-amount $amountClass">${_escapeHtml(amountText)}</td>
        </tr>''');
    }

    return '''<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Báo cáo Giao dịch SpendWise</title>
  <style>
    :root {
      --primary: #0F766E;
      --bg: #F8FAFC;
      --surface: #FFFFFF;
      --surface-alt: #EEF2F6;
      --border: #CBD5E1;
      --text: #0F172A;
      --muted: #475569;
      --income: #15803D;
      --expense: #DC2626;
      --transfer: #1D4ED8;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      padding: 24px;
      font-family: "Be Vietnam Pro", "Segoe UI", Roboto, Arial, sans-serif;
      background: var(--bg);
      color: var(--text);
      line-height: 1.5;
    }
    .container {
      max-width: 1080px;
      margin: 0 auto;
    }
    .header {
      background: var(--primary);
      color: #FFFFFF;
      padding: 24px 28px;
      border-radius: 16px;
      display: flex;
      flex-wrap: wrap;
      justify-content: space-between;
      align-items: center;
      gap: 12px;
    }
    .header h1 {
      margin: 0;
      font-size: 24px;
      font-weight: 700;
    }
    .header p {
      margin: 4px 0 0;
      font-size: 13px;
      opacity: 0.9;
    }
    .print-btn {
      background: rgba(255,255,255,0.18);
      color: #FFFFFF;
      border: 1px solid rgba(255,255,255,0.45);
      border-radius: 10px;
      padding: 8px 16px;
      font-size: 13px;
      font-weight: 600;
      cursor: pointer;
    }
    .summary-grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
      gap: 16px;
      margin: 20px 0;
    }
    .summary-card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 14px;
      padding: 16px 20px;
    }
    .summary-label {
      font-size: 12px;
      font-weight: 600;
      color: var(--muted);
      text-transform: uppercase;
      letter-spacing: 0.4px;
    }
    .summary-value {
      margin-top: 6px;
      font-size: 22px;
      font-weight: 700;
      font-variant-numeric: tabular-nums;
    }
    .income { color: var(--income); }
    .expense { color: var(--expense); }
    .transfer { color: var(--transfer); }
    .neutral { color: var(--text); }
    .table-card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 16px;
      overflow-x: auto;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      min-width: 720px;
    }
    th {
      background: var(--surface-alt);
      color: var(--muted);
      font-size: 12px;
      font-weight: 600;
      text-transform: uppercase;
      text-align: left;
      padding: 12px 14px;
      border-bottom: 1px solid var(--border);
    }
    td {
      padding: 12px 14px;
      font-size: 14px;
      border-bottom: 1px solid #E2E8F0;
      vertical-align: middle;
    }
    tbody tr:nth-child(even) { background: #F8FAFC; }
    tbody tr:last-child td { border-bottom: none; }
    .col-index { width: 44px; color: var(--muted); font-variant-numeric: tabular-nums; }
    .col-date { white-space: nowrap; font-variant-numeric: tabular-nums; }
    .col-detail { font-weight: 600; }
    .col-note { color: var(--muted); }
    .col-amount {
      text-align: right;
      white-space: nowrap;
      font-weight: 700;
      font-variant-numeric: tabular-nums;
    }
    th.col-amount { text-align: right; }
    .badge {
      display: inline-block;
      padding: 3px 10px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 600;
      white-space: nowrap;
    }
    .badge-income { background: rgba(21,128,61,0.12); color: var(--income); }
    .badge-expense { background: rgba(220,38,38,0.12); color: var(--expense); }
    .badge-transfer { background: rgba(29,78,216,0.12); color: var(--transfer); }
    .footer {
      margin-top: 16px;
      font-size: 12px;
      color: var(--muted);
      text-align: center;
    }
    @media print {
      body { padding: 0; background: #FFFFFF; }
      .print-btn { display: none; }
      .header { border-radius: 8px; }
      .table-card, .summary-card { border-color: #CBD5E1; }
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <div>
        <h1>Báo cáo Giao dịch SpendWise</h1>
        <p>Xuất lúc: ${_escapeHtml(exportTime)} • Tổng cộng ${transactions.length} giao dịch</p>
      </div>
      <button class="print-btn" onclick="window.print()">In / Lưu PDF</button>
    </div>

    <div class="summary-grid">
      <div class="summary-card">
        <div class="summary-label">Tổng thu</div>
        <div class="summary-value income">${_escapeHtml(CurrencyFormatter.formatVnd(totalIncome, signMode: AmountSignMode.income))}</div>
      </div>
      <div class="summary-card">
        <div class="summary-label">Tổng chi</div>
        <div class="summary-value expense">${_escapeHtml(CurrencyFormatter.formatVnd(totalExpense, signMode: AmountSignMode.expense))}</div>
      </div>
      <div class="summary-card">
        <div class="summary-label">Chênh lệch thu–chi</div>
        <div class="summary-value $netClass">${_escapeHtml(CurrencyFormatter.formatVnd(netCashFlow, signMode: AmountSignMode.auto))}</div>
      </div>
    </div>

    <div class="table-card">
      <table>
        <thead>
          <tr>
            <th>#</th>
            <th>Ngày giờ</th>
            <th>Loại</th>
            <th>Danh mục / Chi tiết</th>
            <th>Ví</th>
            <th>Ghi chú</th>
            <th class="col-amount">Số tiền (VND)</th>
          </tr>
        </thead>
        <tbody>
          ${rowsBuffer.toString()}
        </tbody>
      </table>
    </div>

    <div class="footer">
      Báo cáo được tạo tự động từ ứng dụng SpendWise. Giao dịch chuyển khoản nội bộ không được tính vào Tổng thu / Tổng chi.
    </div>
  </div>
</body>
</html>''';
  }

  static Uint8List buildUtf8Bytes({
    required List<TransactionModel> transactions,
    required Map<String, WalletWithBalance> walletsById,
    required Map<String, CategoryModel> categoriesById,
    DateTime? generatedAt,
  }) {
    final html = buildHtml(
      transactions: transactions,
      walletsById: walletsById,
      categoriesById: categoriesById,
      generatedAt: generatedAt,
    );
    return Uint8List.fromList(utf8.encode(html));
  }

  static String _escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}

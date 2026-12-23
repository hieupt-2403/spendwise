import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../../categories/domain/category_model.dart';
import '../../transactions/domain/transaction_model.dart';
import '../../wallets/domain/wallet_model.dart';

/// Tạo nội dung CSV chuẩn UTF-8 BOM (mở đúng dấu tiếng Việt trên Excel).
abstract final class TransactionCsvBuilder {
  static const String utf8Bom = '\uFEFF';
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'vi_VN');

  static String buildCsv({
    required List<TransactionModel> transactions,
    required Map<String, WalletWithBalance> walletsById,
    required Map<String, CategoryModel> categoriesById,
  }) {
    final buffer = StringBuffer()
      ..write(utf8Bom)
      ..writeln('Ngày giờ,Loại,Số tiền (VND),Ví,Ví đích,Danh mục,Ghi chú');

    for (final tx in transactions) {
      final dateStr = _dateFormat.format(tx.occurredAt.toLocal());
      final typeStr = tx.type.label;
      final amountStr = tx.amount.toString();
      final walletName = walletsById[tx.walletId]?.wallet.name ?? '';
      final toWalletName = tx.toWalletId == null
          ? ''
          : (walletsById[tx.toWalletId]?.wallet.name ?? '');
      final categoryName = tx.categoryId == null
          ? ''
          : (categoriesById[tx.categoryId]?.name ?? '');
      final note = tx.note ?? '';

      buffer.writeln(
        [
          _escape(dateStr),
          _escape(typeStr),
          amountStr,
          _escape(walletName),
          _escape(toWalletName),
          _escape(categoryName),
          _escape(note),
        ].join(','),
      );
    }

    return buffer.toString();
  }

  static Uint8List buildUtf8Bytes({
    required List<TransactionModel> transactions,
    required Map<String, WalletWithBalance> walletsById,
    required Map<String, CategoryModel> categoriesById,
  }) {
    final csv = buildCsv(
      transactions: transactions,
      walletsById: walletsById,
      categoriesById: categoriesById,
    );
    return Uint8List.fromList(utf8.encode(csv));
  }

  static String _escape(String value) {
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}

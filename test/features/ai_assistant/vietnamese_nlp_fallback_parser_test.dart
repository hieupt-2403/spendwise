import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/ai_assistant/domain/nlp_transaction_draft.dart';
import 'package:spendwise/features/ai_assistant/domain/vietnamese_nlp_fallback_parser.dart';
import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/transactions/domain/transaction_model.dart';
import 'package:spendwise/features/wallets/domain/wallet_model.dart';

void main() {
  const parser = VietnameseNlpFallbackParser();
  final now = DateTime(2026, 12, 23, 14, 30);

  WalletModel makeWallet({
    required String id,
    required String name,
    WalletType type = WalletType.cash,
    bool isArchived = false,
  }) {
    return WalletModel(
      id: id,
      userId: null,
      name: name,
      type: type,
      initialBalance: 0,
      colorHex: '#0F766E',
      iconKey: 'payments',
      isArchived: isArchived,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
  }

  CategoryModel makeCategory({
    required String id,
    required String name,
    required CategoryType type,
    bool isDefault = true,
  }) {
    return CategoryModel(
      id: id,
      userId: null,
      name: name,
      type: type,
      iconKey: 'category',
      colorHex: '#475569',
      isDefault: isDefault,
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
  }

  final wallets = [
    makeWallet(id: 'w-cash', name: 'Tiền mặt', type: WalletType.cash),
    makeWallet(id: 'w-tcb', name: 'Techcombank', type: WalletType.bank),
    makeWallet(id: 'w-momo', name: 'MoMo', type: WalletType.eWallet),
    makeWallet(
      id: 'w-old',
      name: 'Ví cũ',
      type: WalletType.cash,
      isArchived: true,
    ),
  ];

  final categories = [
    makeCategory(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'Ăn uống',
      type: CategoryType.expense,
    ),
    makeCategory(
      id: '00000000-0000-4000-8000-000000000002',
      name: 'Di chuyển',
      type: CategoryType.expense,
    ),
    makeCategory(
      id: '00000000-0000-4000-8000-000000000003',
      name: 'Mua sắm',
      type: CategoryType.expense,
    ),
    makeCategory(
      id: '00000000-0000-4000-8000-000000000004',
      name: 'Hóa đơn',
      type: CategoryType.expense,
    ),
    makeCategory(
      id: '00000000-0000-4000-8000-000000000006',
      name: 'Sức khỏe',
      type: CategoryType.expense,
    ),
    makeCategory(
      id: '00000000-0000-4000-8000-000000000008',
      name: 'Lương',
      type: CategoryType.income,
    ),
    makeCategory(
      id: '00000000-0000-4000-8000-000000000009',
      name: 'Thưởng',
      type: CategoryType.income,
    ),
    makeCategory(
      id: kDefaultOtherExpenseCategoryId,
      name: 'Khác',
      type: CategoryType.expense,
    ),
    makeCategory(
      id: kDefaultOtherIncomeCategoryId,
      name: 'Khác',
      type: CategoryType.income,
    ),
    makeCategory(
      id: 'cat-pet',
      name: 'Thú cưng',
      type: CategoryType.expense,
      isDefault: false,
    ),
  ];

  group('VietnameseNlpFallbackParser', () {
    test('tách chính xác 1 khoản chi và map ví + danh mục', () {
      final result = parser.parse(
        rawText: 'Sáng ăn phở bò 45k bằng MoMo',
        wallets: wallets,
        categories: categories,
        defaultWalletId: 'w-cash',
        referenceNow: now,
      );

      expect(result.parseSource, NlpParseSource.localFallback);
      expect(result.drafts.length, 1);
      final draft = result.drafts.single;
      expect(draft.type, TransactionType.expense);
      expect(draft.amount, 45000);
      expect(draft.walletId, 'w-momo');
      expect(draft.categoryId, '00000000-0000-4000-8000-000000000001');
      expect(draft.isValid, isTrue);
    });

    test('tách đa khoản thu/chi hỗn hợp và tự gán ví Techcombank', () {
      final result = parser.parse(
        rawText:
            'Sáng ăn phở 45k, đổ xăng 80k, chiều nhận lương 12tr vào Techcombank',
        wallets: wallets,
        categories: categories,
        defaultWalletId: 'w-cash',
        referenceNow: now,
      );

      expect(result.drafts.length, 3);

      expect(result.drafts[0].type, TransactionType.expense);
      expect(result.drafts[0].amount, 45000);
      expect(result.drafts[0].categoryId, '00000000-0000-4000-8000-000000000001');
      expect(result.drafts[0].walletId, 'w-cash');

      expect(result.drafts[1].type, TransactionType.expense);
      expect(result.drafts[1].amount, 80000);
      expect(result.drafts[1].categoryId, '00000000-0000-4000-8000-000000000002');
      expect(result.drafts[1].walletId, 'w-cash');

      expect(result.drafts[2].type, TransactionType.income);
      expect(result.drafts[2].amount, 12000000);
      expect(result.drafts[2].categoryId, '00000000-0000-4000-8000-000000000008');
      expect(result.drafts[2].walletId, 'w-tcb');
    });

    test('tách đa khoản không dấu phẩy và giữ nguyên khoản gộp dấu phẩy không có tiền', () {
      final noComma = parser.parse(
        rawText: 'Ăn phở 45k đổ xăng 80k',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(noComma.drafts.map((d) => d.amount).toList(), [45000, 80000]);

      final singleGrouped = parser.parse(
        rawText: 'Mua cơm gà, nước ngọt 55k',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(singleGrouped.drafts.length, 1);
      expect(singleGrouped.drafts.single.amount, 55000);
    });

    test('hiểu đầy đủ các đơn vị tiền tệ tiếng Việt', () {
      final cases = <String, int>{
        'Cà phê 35k': 35000,
        'Gửi xe 5 nghìn': 5000,
        'Trà đá 10 ngàn': 10000,
        'Mua đồ 1.5tr': 1500000,
        'Đóng trọ 1,5 triệu': 1500000,
        'Mua bàn 1tr2': 1200000,
        'Mua ghế 1tr25': 1250000,
        'Mua tai nghe 1 triệu 500k': 1500000,
        'Mua áo 2 củ': 2000000,
        'Mua giày 2 củ 5': 2500000,
        'Ăn vặt 3 xị': 300000,
        'Siêu thị 120.000đ': 120000,
        'Nạp tiền 250000': 250000,
        'Sửa xe 1.200k': 1200000,
        'Mua đất 2 tỷ': 2000000000,
      };

      for (final entry in cases.entries) {
        final res = parser.parse(
          rawText: entry.key,
          wallets: wallets,
          categories: categories,
          referenceNow: now,
        );
        expect(res.drafts.length, 1, reason: 'Failed on: ${entry.key}');
        expect(res.drafts.single.amount, entry.value, reason: entry.key);
      }
    });

    test('nhận diện chuyển khoản 2 ví và phân biệt với nhận chuyển khoản', () {
      final transferRes = parser.parse(
        rawText: 'Chuyển khoản 500k từ Tiền mặt sang Techcombank',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );

      expect(transferRes.drafts.length, 1);
      final transfer = transferRes.drafts.single;
      expect(transfer.type, TransactionType.transfer);
      expect(transfer.amount, 500000);
      expect(transfer.walletId, 'w-cash');
      expect(transfer.toWalletId, 'w-tcb');
      expect(transfer.categoryId, isNull);
      expect(transfer.isValid, isTrue);

      // Khi chỉ có 1 ví active -> cảnh báo chuyển khoản không hợp lệ
      final oneWalletTransfer = parser.parse(
        rawText: 'Chuyển khoản 500k',
        wallets: [wallets.first],
        categories: categories,
        referenceNow: now,
      );
      expect(oneWalletTransfer.drafts.single.toWalletId, isNull);
      expect(oneWalletTransfer.drafts.single.isTransferValid, isFalse);
      expect(oneWalletTransfer.drafts.single.validationWarning, isNotNull);

      // "Nhận chuyển khoản" là income, không nhầm transfer; "Đi chợ" là expense
      final incomeRes = parser.parse(
        rawText: 'Nhận chuyển khoản 2tr từ bạn, đi chợ 150k',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(incomeRes.drafts.length, 2);
      expect(incomeRes.drafts[0].type, TransactionType.income);
      expect(incomeRes.drafts[1].type, TransactionType.expense);
    });

    test('xử lý mốc ngày tương đối, kế thừa ngày đầu câu và kẹp ngày tương lai', () {
      final inherited = parser.parse(
        rawText: 'Hôm qua ăn phở 45k, đổ xăng 80k, hôm nay cà phê 30k',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );

      expect(inherited.drafts.length, 3);
      expect(inherited.drafts[0].occurredAt.day, 22);
      expect(inherited.drafts[1].occurredAt.day, 22);
      expect(inherited.drafts[2].occurredAt.day, 23);

      final explicitAndFuture = parser.parse(
        rawText:
            'Hôm kia mua sách 90k; ngày 15/12 ăn tối 200k; ngày mai mua quà 300k; 31/12/2099 du lịch 5tr',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );

      expect(explicitAndFuture.drafts.length, 4);
      expect(explicitAndFuture.drafts[0].occurredAt.day, 21);
      expect(explicitAndFuture.drafts[1].occurredAt.month, 12);
      expect(explicitAndFuture.drafts[1].occurredAt.day, 15);
      expect(explicitAndFuture.drafts[2].occurredAt.isAfter(now), isFalse);
      expect(explicitAndFuture.drafts[2].occurredAt, now);
      expect(explicitAndFuture.drafts[3].occurredAt, now);
    });

    test('kẹp số tiền vượt maxAmount, cắt note <= 200 và map danh mục tùy chỉnh / Khác', () {
      final longNote = '${'Mua đồ dùng '.padRight(240, 'x')} 50k';
      final clampRes = parser.parse(
        rawText: longNote,
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(clampRes.drafts.single.note.length, lessThanOrEqualTo(200));

      final overMaxRes = parser.parse(
        rawText: 'Trúng số 2000 tỷ',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(overMaxRes.drafts.single.amount, TransactionConstraints.maxAmount);

      final customAndOther = parser.parse(
        rawText: 'Tắm cho thú cưng 180k, chi linh tinh 40k, nhận lộc 100k',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(customAndOther.drafts[0].categoryId, 'cat-pet');
      expect(customAndOther.drafts[1].categoryId, kDefaultOtherExpenseCategoryId);
      expect(customAndOther.drafts[2].type, TransactionType.income);
      expect(customAndOther.drafts[2].categoryId, kDefaultOtherIncomeCategoryId);
    });

    test('trả về danh sách rỗng kèm thông báo thân thiện khi rỗng hoặc thiếu số tiền', () {
      final emptyRes = parser.parse(
        rawText: '   ',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(emptyRes.isEmpty, isTrue);
      expect(emptyRes.noticeMessage, isNotEmpty);

      final noAmountRes = parser.parse(
        rawText: 'Hôm nay trời đẹp đi dạo công viên',
        wallets: wallets,
        categories: categories,
        referenceNow: now,
      );
      expect(noAmountRes.isEmpty, isTrue);
      expect(noAmountRes.noticeMessage, contains('Ví dụ'.toLowerCase()));
    });
  });
}

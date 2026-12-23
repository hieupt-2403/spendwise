import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/tables/sync_columns.dart';
import 'package:spendwise/features/sync/data/sync_table_mapper.dart';

void main() {
  group('SyncTableMapper', () {
    test('định nghĩa đúng thứ tự 11 bảng cha -> con và ngược lại con -> cha', () {
      expect(SyncTableMapper.syncOrder, const [
        'profiles',
        'wallets',
        'categories',
        'recurring_rules',
        'transactions',
        'budgets',
        'saving_goals',
        'saving_goal_contributions',
        'split_bills',
        'split_bill_participants',
        'ai_chat_messages',
      ]);
      expect(
        SyncTableMapper.clearOrder,
        const [
          'split_bill_participants',
          'split_bills',
          'saving_goal_contributions',
          'saving_goals',
          'budgets',
          'transactions',
          'recurring_rules',
          'categories',
          'wallets',
          'ai_chat_messages',
          'profiles',
        ],
      );
      expect(SyncTableMapper.clearOrder.toSet(), SyncTableMapper.syncOrder.toSet());
    });

    test('chuẩn hóa timestamp sang UTC ISO-8601 và parse về UTC', () {
      final localLike = DateTime.utc(2026, 12, 23, 10, 30, 45).toLocal();
      final iso = SyncTableMapper.formatUtcIso(localLike);
      expect(iso.endsWith('Z'), isTrue);

      final parsed = SyncTableMapper.parseUtcDateTime('2026-12-23T17:30:45+07:00');
      expect(parsed.isUtc, isTrue);
      expect(parsed, DateTime.utc(2026, 12, 23, 10, 30, 45));
      expect(SyncTableMapper.parseNullableUtcDateTime(null), isNull);
      expect(SyncTableMapper.parseNullableUtcDateTime(''), isNull);
    });

    test('profiles không chứa user_id và ánh xạ đúng các trường mặc định', () {
      final now = DateTime.utc(2026, 12, 23, 12, 0, 0);
      final row = Profile(
        id: 'user-1',
        displayName: 'Dương',
        currency: 'VND',
        locale: 'vi_VN',
        createdAt: now,
        updatedAt: now,
        deletedAt: null,
        syncStatus: SyncStatus.pending,
        lastSyncedAt: null,
      );

      final json = SyncTableMapper.profileToSupabaseJson(row);
      expect(json.containsKey('user_id'), isFalse);
      expect(json['id'], 'user-1');
      expect(json['display_name'], 'Dương');

      final companion = SyncTableMapper.profileFromSupabaseJson(
        json,
        lastSyncedAtUtc: now,
      );
      expect(companion.id.value, 'user-1');
      expect(companion.displayName.value, 'Dương');
      expect(companion.syncStatus.value, SyncStatus.synced);
      expect(companion.lastSyncedAt.value, now);
    });

    test('budgets serialize start_month dạng YYYY-MM-DD và alert_thresholds dạng JSONB List/String', () {
      final now = DateTime.utc(2026, 12, 23, 8, 0, 0);
      final startMonth = DateTime.utc(2026, 12, 1);
      final budget = Budget(
        id: 'b-1',
        userId: 'u-1',
        categoryId: '00000000-0000-4000-8000-000000000001',
        amountLimit: 5000000,
        period: 'monthly',
        startMonth: startMonth,
        alertThresholds: const [75, 90, 100],
        createdAt: now,
        updatedAt: now,
        deletedAt: null,
        syncStatus: SyncStatus.pending,
        lastSyncedAt: null,
      );

      final json = SyncTableMapper.budgetToSupabaseJson(budget);
      expect(json['start_month'], '2026-12-01');
      expect(json['alert_thresholds'], [75, 90, 100]);

      final fromList = SyncTableMapper.budgetFromSupabaseJson({
        ...json,
        'alert_thresholds': <dynamic>[80, 100],
      });
      expect(fromList.startMonth.value, DateTime.utc(2026, 12, 1));
      expect(fromList.alertThresholds.value, [80, 100]);

      final fromString = SyncTableMapper.budgetFromSupabaseJson({
        ...json,
        'start_month': '2026-11-01T00:00:00Z',
        'alert_thresholds': '[70, 95]',
      });
      expect(fromString.startMonth.value, DateTime.utc(2026, 11, 1));
      expect(fromString.alertThresholds.value, [70, 95]);
    });

    test('recurring_rules giữ key JSON là interval', () {
      final now = DateTime.utc(2026, 12, 23, 8, 0, 0);
      final rule = RecurringRule(
        id: 'rr-1',
        userId: 'u-1',
        type: 'expense',
        amount: 200000,
        walletId: 'w-1',
        categoryId: 'c-1',
        note: 'Internet',
        frequency: 'monthly',
        interval: 2,
        startDate: now,
        endDate: null,
        nextRunAt: now,
        isActive: true,
        createdAt: now,
        updatedAt: now,
        deletedAt: null,
        syncStatus: SyncStatus.pending,
        lastSyncedAt: null,
      );

      final json = SyncTableMapper.recurringRuleToSupabaseJson(rule);
      expect(json['interval'], 2);

      final companion = SyncTableMapper.recurringRuleFromSupabaseJson(json);
      expect(companion.interval.value, 2);
      expect(companion.frequency.value, 'monthly');
    });

    test('categories luôn bỏ qua 11 danh mục mặc định is_default == true', () {
      final now = DateTime.utc(2026, 12, 23, 8, 0, 0);
      final defaultCat = Category(
        id: '00000000-0000-4000-8000-000000000001',
        userId: null,
        name: 'Ăn uống',
        type: 'expense',
        icon: 'restaurant',
        color: '#C2410C',
        isDefault: true,
        isArchived: false,
        sortOrder: 1,
        createdAt: now,
        updatedAt: now,
        deletedAt: null,
        syncStatus: SyncStatus.synced,
        lastSyncedAt: null,
      );
      final customCat = defaultCat.copyWith(
        id: 'c-custom',
        userId: const Value('u-1'),
        name: 'Cà phê',
        isDefault: false,
      );

      expect(SyncTableMapper.shouldSyncCategoryRow(defaultCat), isFalse);
      expect(SyncTableMapper.shouldSyncCategoryRow(customCat), isTrue);

      expect(
        SyncTableMapper.shouldApplyRemoteCategory({
          'id': '00000000-0000-4000-8000-000000000001',
          'user_id': null,
          'is_default': true,
        }),
        isFalse,
      );
      expect(
        SyncTableMapper.shouldApplyRemoteCategory({
          'id': 'c-custom',
          'user_id': 'u-1',
          'is_default': false,
        }),
        isTrue,
      );
    });
  });
}

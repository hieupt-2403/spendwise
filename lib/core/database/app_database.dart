import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'daos/ai_chat_messages_dao.dart';
import 'daos/app_settings_dao.dart';
import 'daos/budgets_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/goals_dao.dart';
import 'daos/profiles_dao.dart';
import 'daos/recurring_rules_dao.dart';
import 'daos/split_bills_dao.dart';
import 'daos/sync_dao.dart';
import 'daos/transactions_dao.dart';
import 'daos/wallets_dao.dart';
import 'tables/ai_chat_messages_table.dart';
import 'tables/app_settings_table.dart';
import 'tables/budgets_table.dart';
import 'tables/categories_table.dart';
import 'tables/db_converters.dart';
import 'tables/profiles_table.dart';
import 'tables/recurring_rules_table.dart';
import 'tables/saving_goal_contributions_table.dart';
import 'tables/saving_goals_table.dart';
import 'tables/split_bill_participants_table.dart';
import 'tables/split_bills_table.dart';
import 'tables/sync_columns.dart';
import 'tables/transactions_table.dart';
import 'tables/wallets_table.dart';

part 'app_database.g.dart';

/// Provider Riverpod toàn cục cho cơ sở dữ liệu Drift cục bộ.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

@DriftDatabase(
  tables: [
    Profiles,
    Wallets,
    Categories,
    RecurringRules,
    Transactions,
    Budgets,
    SavingGoals,
    SavingGoalContributions,
    SplitBills,
    SplitBillParticipants,
    AiChatMessages,
    AppSettings,
  ],
  daos: [
    WalletsDao,
    CategoriesDao,
    TransactionsDao,
    BudgetsDao,
    GoalsDao,
    SplitBillsDao,
    RecurringRulesDao,
    AiChatMessagesDao,
    AppSettingsDao,
    ProfilesDao,
    SyncDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(
          executor ??
              driftDatabase(
                name: 'spendwise_db',
                web: DriftWebOptions(
                  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                  driftWorker: Uri.parse('drift_worker.js'),
                ),
              ),
        );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexes();
          await _seedDefaultCategories();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await _seedDefaultCategories();
        },
      );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_wallets_user_id ON wallets(user_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_categories_user_id ON categories(user_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_user_id ON transactions(user_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_occurred_at ON transactions(occurred_at DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_wallet_id ON transactions(wallet_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transactions_category_id ON transactions(category_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_budgets_user_id ON budgets(user_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_budgets_category_id ON budgets(category_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_saving_goals_user_id ON saving_goals(user_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_split_bills_user_id ON split_bills(user_id)',
    );
  }

  /// Seed 11 danh mục mặc định khớp `supabase/seed.sql` và `specs/010-wallets-categories`.
  Future<void> _seedDefaultCategories() async {
    final now = DateTime.now();
    final defaults = [
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000001',
        name: 'Ăn uống',
        type: 'expense',
        icon: 'restaurant',
        color: '#C2410C',
        sortOrder: 1,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000002',
        name: 'Di chuyển',
        type: 'expense',
        icon: 'directions_car',
        color: '#0369A1',
        sortOrder: 2,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000003',
        name: 'Mua sắm',
        type: 'expense',
        icon: 'shopping_bag',
        color: '#DB2777',
        sortOrder: 3,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000004',
        name: 'Hóa đơn',
        type: 'expense',
        icon: 'receipt_long',
        color: '#4F46E5',
        sortOrder: 4,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000005',
        name: 'Giải trí',
        type: 'expense',
        icon: 'sports_esports',
        color: '#7C3AED',
        sortOrder: 5,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000006',
        name: 'Sức khỏe',
        type: 'expense',
        icon: 'medical_services',
        color: '#DC2626',
        sortOrder: 6,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000007',
        name: 'Giáo dục',
        type: 'expense',
        icon: 'school',
        color: '#0F766E',
        sortOrder: 7,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000008',
        name: 'Lương',
        type: 'income',
        icon: 'payments',
        color: '#15803D',
        sortOrder: 8,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000009',
        name: 'Thưởng',
        type: 'income',
        icon: 'redeem',
        color: '#A16207',
        sortOrder: 9,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000010',
        name: 'Khác',
        type: 'expense',
        icon: 'category',
        color: '#475569',
        sortOrder: 10,
        now: now,
      ),
      _defaultCategory(
        id: '00000000-0000-4000-8000-000000000011',
        name: 'Khác',
        type: 'income',
        icon: 'category',
        color: '#475569',
        sortOrder: 11,
        now: now,
      ),
    ];

    await batch((b) {
      b.insertAll(
        categories,
        defaults,
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  CategoriesCompanion _defaultCategory({
    required String id,
    required String name,
    required String type,
    required String icon,
    required String color,
    required int sortOrder,
    required DateTime now,
  }) {
    return CategoriesCompanion.insert(
      id: id,
      userId: const Value(null),
      name: name,
      type: type,
      icon: icon,
      color: color,
      isDefault: const Value(true),
      isArchived: const Value(false),
      sortOrder: Value(sortOrder),
      createdAt: Value(now),
      updatedAt: Value(now),
      syncStatus: const Value(SyncStatus.synced),
    );
  }
}

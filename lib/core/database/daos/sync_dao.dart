import 'package:drift/drift.dart';

import '../../../features/sync/data/sync_table_mapper.dart';
import '../../../features/sync/domain/sync_models.dart';
import '../app_database.dart';
import '../tables/ai_chat_messages_table.dart';
import '../tables/app_settings_table.dart';
import '../tables/budgets_table.dart';
import '../tables/categories_table.dart';
import '../tables/profiles_table.dart';
import '../tables/recurring_rules_table.dart';
import '../tables/saving_goal_contributions_table.dart';
import '../tables/saving_goals_table.dart';
import '../tables/split_bill_participants_table.dart';
import '../tables/split_bills_table.dart';
import '../tables/sync_columns.dart';
import '../tables/transactions_table.dart';
import '../tables/wallets_table.dart';

part 'sync_dao.g.dart';

@DriftAccessor(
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
)
class SyncDao extends DatabaseAccessor<AppDatabase> with _$SyncDaoMixin {
  SyncDao(super.db);

  /// Gán quyền sở hữu dữ liệu Guest (`userId IS NULL`) cho [userId] trong 1 transaction.
  /// Luôn giữ nguyên 11 danh mục mặc định (`isDefault == true`).
  Future<int> claimGuestData(String userId) async {
    final nowUtc = DateTime.now().toUtc();
    return transaction(() async {
      var claimed = 0;

      claimed += await (update(wallets)..where((t) => t.userId.isNull())).write(
        WalletsCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(categories)
            ..where((t) => t.userId.isNull() & t.isDefault.equals(false)))
          .write(
        CategoriesCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(recurringRules)
            ..where((t) => t.userId.isNull()))
          .write(
        RecurringRulesCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(transactions)
            ..where((t) => t.userId.isNull()))
          .write(
        TransactionsCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(budgets)..where((t) => t.userId.isNull())).write(
        BudgetsCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(savingGoals)
            ..where((t) => t.userId.isNull()))
          .write(
        SavingGoalsCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(savingGoalContributions)
            ..where((t) => t.userId.isNull()))
          .write(
        SavingGoalContributionsCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(splitBills)..where((t) => t.userId.isNull()))
          .write(
        SplitBillsCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(splitBillParticipants)
            ..where((t) => t.userId.isNull()))
          .write(
        SplitBillParticipantsCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      claimed += await (update(aiChatMessages)
            ..where((t) => t.userId.isNull()))
          .write(
        AiChatMessagesCompanion(
          userId: Value(userId),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(nowUtc),
        ),
      );

      return claimed;
    });
  }

  /// Đếm tổng số bản ghi đang chờ đồng bộ (`pending`) trên 11 bảng.
  Future<int> countPendingChanges({String? userId}) async {
    return _countBySyncStatus(SyncStatus.pending, userId: userId);
  }

  /// Đếm tổng số bản ghi đang bị đánh dấu xung đột (`conflict`) trên 11 bảng.
  Future<int> countConflictChanges({String? userId}) async {
    return _countBySyncStatus(SyncStatus.conflict, userId: userId);
  }

  Future<int> _countBySyncStatus(SyncStatus status, {String? userId}) async {
    final sql = _buildStatusCountSql(hasUserFilter: userId != null);
    final variables = userId != null
        ? [Variable.withString(status.name), Variable.withString(userId)]
        : [Variable.withString(status.name)];

    final row = await customSelect(sql, variables: variables).getSingle();
    return row.read<int>('total_count');
  }

  /// Stream reactive theo dõi số thay đổi `pending` trên 11 bảng (loại trừ `categories.is_default`).
  Stream<int> watchPendingCount({String? userId}) {
    final sql = _buildStatusCountSql(hasUserFilter: userId != null);
    final variables = userId != null
        ? [
            Variable.withString(SyncStatus.pending.name),
            Variable.withString(userId),
          ]
        : [Variable.withString(SyncStatus.pending.name)];

    return customSelect(
      sql,
      variables: variables,
      readsFrom: {
        profiles,
        wallets,
        categories,
        recurringRules,
        transactions,
        budgets,
        savingGoals,
        savingGoalContributions,
        splitBills,
        splitBillParticipants,
        aiChatMessages,
      },
    ).watchSingle().map((row) => row.read<int>('total_count'));
  }

  String _buildStatusCountSql({required bool hasUserFilter}) {
    if (!hasUserFilter) {
      return '''
        SELECT (
          (SELECT COUNT(*) FROM profiles WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM wallets WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM categories WHERE is_default = 0 AND sync_status = ?1) +
          (SELECT COUNT(*) FROM recurring_rules WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM transactions WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM budgets WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM saving_goals WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM saving_goal_contributions WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM split_bills WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM split_bill_participants WHERE sync_status = ?1) +
          (SELECT COUNT(*) FROM ai_chat_messages WHERE sync_status = ?1)
        ) AS total_count
      ''';
    }
    return '''
      SELECT (
        (SELECT COUNT(*) FROM profiles WHERE id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM wallets WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM categories WHERE user_id = ?2 AND is_default = 0 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM recurring_rules WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM transactions WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM budgets WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM saving_goals WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM saving_goal_contributions WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM split_bills WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM split_bill_participants WHERE user_id = ?2 AND sync_status = ?1) +
        (SELECT COUNT(*) FROM ai_chat_messages WHERE user_id = ?2 AND sync_status = ?1)
      ) AS total_count
    ''';
  }

  /// Lấy các bản ghi `pending` của [userId] cho [tableName] theo định dạng JSON chuẩn Supabase.
  Future<List<Map<String, dynamic>>> getPendingRowsForTable({
    required String tableName,
    required String userId,
  }) async {
    switch (tableName) {
      case 'profiles':
        final rows = await (select(profiles)
              ..where(
                (t) =>
                    t.id.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.profileToSupabaseJson).toList();
      case 'wallets':
        final rows = await (select(wallets)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.walletToSupabaseJson).toList();
      case 'categories':
        final rows = await (select(categories)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.isDefault.equals(false) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.categoryToSupabaseJson).toList();
      case 'recurring_rules':
        final rows = await (select(recurringRules)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.recurringRuleToSupabaseJson).toList();
      case 'transactions':
        final rows = await (select(transactions)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.transactionToSupabaseJson).toList();
      case 'budgets':
        final rows = await (select(budgets)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.budgetToSupabaseJson).toList();
      case 'saving_goals':
        final rows = await (select(savingGoals)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.savingGoalToSupabaseJson).toList();
      case 'saving_goal_contributions':
        final rows = await (select(savingGoalContributions)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows
            .map(SyncTableMapper.savingGoalContributionToSupabaseJson)
            .toList();
      case 'split_bills':
        final rows = await (select(splitBills)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.splitBillToSupabaseJson).toList();
      case 'split_bill_participants':
        final rows = await (select(splitBillParticipants)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows
            .map(SyncTableMapper.splitBillParticipantToSupabaseJson)
            .toList();
      case 'ai_chat_messages':
        final rows = await (select(aiChatMessages)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .get();
        return rows.map(SyncTableMapper.aiChatMessageToSupabaseJson).toList();
      default:
        throw ArgumentError.value(tableName, 'tableName', 'Unknown sync table');
    }
  }

  /// Áp dụng dữ liệu kéo từ Supabase vào Drift theo LWW + bảo toàn toàn vẹn cha-con xóa mềm.
  Future<SyncPullStats> applyPulledRows({
    required String tableName,
    required String userId,
    required List<Map<String, dynamic>> remoteRows,
  }) async {
    if (remoteRows.isEmpty) {
      return const SyncPullStats.empty();
    }

    final nowUtc = DateTime.now().toUtc();
    var pulledCount = 0;
    var appliedCount = 0;
    var conflictCount = 0;
    DateTime? maxServerUpdatedAt;

    await transaction(() async {
      for (final raw in remoteRows) {
        if (tableName == 'categories' &&
            !SyncTableMapper.shouldApplyRemoteCategory(raw)) {
          continue;
        }
        pulledCount++;

        final rowId = raw['id'] as String?;
        try {
          if (rowId == null || rowId.isEmpty) {
            conflictCount++;
            continue;
          }

          final remoteUpdatedAt =
              SyncTableMapper.parseUtcDateTime(raw['updated_at']);
          if (maxServerUpdatedAt == null ||
              remoteUpdatedAt.isAfter(maxServerUpdatedAt!)) {
            maxServerUpdatedAt = remoteUpdatedAt;
          }

          final remoteDeletedAt =
              SyncTableMapper.parseNullableUtcDateTime(raw['deleted_at']);
          final localState = await _getLocalSyncMeta(tableName, rowId);

          if (localState != null && localState.syncStatus == SyncStatus.pending) {
            // Last-Write-Wins: chỉ ghi đè bản đang chờ đẩy khi server thực sự mới hơn.
            if (!remoteUpdatedAt.isAfter(localState.updatedAtUtc)) {
              continue;
            }
          }

          if (remoteDeletedAt == null) {
            final integrity = await _checkRequiredParents(
              tableName: tableName,
              raw: raw,
            );
            if (!integrity.isValid) {
              if (localState != null) {
                await markRowConflict(tableName: tableName, rowId: rowId);
              } else if (integrity.softDeletedParentAt != null) {
                await _upsertConflictSoftDeletedChild(
                  tableName: tableName,
                  raw: raw,
                  deletedAtUtc: integrity.softDeletedParentAt!,
                  syncedAtUtc: nowUtc,
                );
              }
              conflictCount++;
              continue;
            }
          }

          await _upsertRemoteRow(
            tableName: tableName,
            raw: raw,
            syncStatus: SyncStatus.synced,
            lastSyncedAtUtc: nowUtc,
          );
          appliedCount++;

          if (remoteDeletedAt != null) {
            conflictCount += await _markPendingActiveChildrenConflict(
              parentTable: tableName,
              parentId: rowId,
            );
          }
        } catch (_) {
          if (rowId != null && rowId.isNotEmpty) {
            await markRowConflict(tableName: tableName, rowId: rowId);
          }
          conflictCount++;
        }
      }
    });

    return SyncPullStats(
      pulledCount: pulledCount,
      appliedCount: appliedCount,
      conflictCount: conflictCount,
      maxServerUpdatedAt: maxServerUpdatedAt,
    );
  }

  /// Đánh dấu các bản ghi vừa đẩy lên Supabase thành `synced` kèm `updated_at` chuẩn server.
  Future<void> markRowsSynced({
    required String tableName,
    required List<Map<String, dynamic>> serverRows,
    required DateTime syncedAtUtc,
  }) async {
    if (serverRows.isEmpty) return;
    final syncedUtc = syncedAtUtc.toUtc();

    await transaction(() async {
      for (final row in serverRows) {
        final id = row['id'] as String?;
        if (id == null || id.isEmpty) continue;
        final serverUpdatedAt = row['updated_at'] != null
            ? SyncTableMapper.parseUtcDateTime(row['updated_at'])
            : syncedUtc;

        switch (tableName) {
          case 'profiles':
            await (update(profiles)..where((t) => t.id.equals(id))).write(
              ProfilesCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'wallets':
            await (update(wallets)..where((t) => t.id.equals(id))).write(
              WalletsCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'categories':
            await (update(categories)..where((t) => t.id.equals(id))).write(
              CategoriesCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'recurring_rules':
            await (update(recurringRules)..where((t) => t.id.equals(id))).write(
              RecurringRulesCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'transactions':
            await (update(transactions)..where((t) => t.id.equals(id))).write(
              TransactionsCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'budgets':
            await (update(budgets)..where((t) => t.id.equals(id))).write(
              BudgetsCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'saving_goals':
            await (update(savingGoals)..where((t) => t.id.equals(id))).write(
              SavingGoalsCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'saving_goal_contributions':
            await (update(savingGoalContributions)
                  ..where((t) => t.id.equals(id)))
                .write(
              SavingGoalContributionsCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'split_bills':
            await (update(splitBills)..where((t) => t.id.equals(id))).write(
              SplitBillsCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'split_bill_participants':
            await (update(splitBillParticipants)
                  ..where((t) => t.id.equals(id)))
                .write(
              SplitBillParticipantsCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
          case 'ai_chat_messages':
            await (update(aiChatMessages)..where((t) => t.id.equals(id))).write(
              AiChatMessagesCompanion(
                updatedAt: Value(serverUpdatedAt),
                syncStatus: const Value(SyncStatus.synced),
                lastSyncedAt: Value(syncedUtc),
              ),
            );
        }
      }
    });
  }

  /// Đánh dấu một dòng cụ thể sang trạng thái `conflict`.
  Future<void> markRowConflict({
    required String tableName,
    required String rowId,
  }) async {
    switch (tableName) {
      case 'profiles':
        await (update(profiles)..where((t) => t.id.equals(rowId))).write(
          const ProfilesCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'wallets':
        await (update(wallets)..where((t) => t.id.equals(rowId))).write(
          const WalletsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'categories':
        await (update(categories)
              ..where((t) => t.id.equals(rowId) & t.isDefault.equals(false)))
            .write(
          const CategoriesCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'recurring_rules':
        await (update(recurringRules)..where((t) => t.id.equals(rowId))).write(
          const RecurringRulesCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'transactions':
        await (update(transactions)..where((t) => t.id.equals(rowId))).write(
          const TransactionsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'budgets':
        await (update(budgets)..where((t) => t.id.equals(rowId))).write(
          const BudgetsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'saving_goals':
        await (update(savingGoals)..where((t) => t.id.equals(rowId))).write(
          const SavingGoalsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'saving_goal_contributions':
        await (update(savingGoalContributions)
              ..where((t) => t.id.equals(rowId)))
            .write(
          const SavingGoalContributionsCompanion(
            syncStatus: Value(SyncStatus.conflict),
          ),
        );
      case 'split_bills':
        await (update(splitBills)..where((t) => t.id.equals(rowId))).write(
          const SplitBillsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'split_bill_participants':
        await (update(splitBillParticipants)
              ..where((t) => t.id.equals(rowId)))
            .write(
          const SplitBillParticipantsCompanion(
            syncStatus: Value(SyncStatus.conflict),
          ),
        );
      case 'ai_chat_messages':
        await (update(aiChatMessages)..where((t) => t.id.equals(rowId))).write(
          const AiChatMessagesCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
    }
  }

  /// Xóa sạch dữ liệu cá nhân theo thứ tự con -> cha trong 1 transaction khi đăng xuất.
  /// Giữ nguyên 11 danh mục mặc định (`isDefault == true`) và cài đặt thiết bị (`theme_mode`, `pin_hash`, `biometric_enabled`, `reminder_*`).
  Future<void> clearUserData() async {
    await transaction(() async {
      for (final tableName in SyncTableMapper.clearOrder) {
        switch (tableName) {
          case 'split_bill_participants':
            await delete(splitBillParticipants).go();
          case 'split_bills':
            await delete(splitBills).go();
          case 'saving_goal_contributions':
            await delete(savingGoalContributions).go();
          case 'saving_goals':
            await delete(savingGoals).go();
          case 'budgets':
            await delete(budgets).go();
          case 'transactions':
            await delete(transactions).go();
          case 'recurring_rules':
            await delete(recurringRules).go();
          case 'categories':
            await (delete(categories)..where((c) => c.isDefault.equals(false)))
                .go();
          case 'wallets':
            await delete(wallets).go();
          case 'ai_chat_messages':
            await delete(aiChatMessages).go();
          case 'profiles':
            await delete(profiles).go();
        }
      }

      await (delete(appSettings)
            ..where(
              (s) =>
                  s.key.isIn(const [
                    'auth_session_mode',
                    'auth_cached_session',
                    'sync_last_synced_at',
                    'sync_last_error',
                  ]) |
                  s.key.like('last_%'),
            ))
          .go();
    });
  }

  Future<_LocalRowMeta?> _getLocalSyncMeta(
    String tableName,
    String rowId,
  ) async {
    switch (tableName) {
      case 'profiles':
        final r = await (select(profiles)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'wallets':
        final r = await (select(wallets)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'categories':
        final r = await (select(categories)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'recurring_rules':
        final r = await (select(recurringRules)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'transactions':
        final r = await (select(transactions)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'budgets':
        final r = await (select(budgets)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'saving_goals':
        final r = await (select(savingGoals)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'saving_goal_contributions':
        final r = await (select(savingGoalContributions)
              ..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'split_bills':
        final r = await (select(splitBills)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'split_bill_participants':
        final r = await (select(splitBillParticipants)
              ..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      case 'ai_chat_messages':
        final r = await (select(aiChatMessages)..where((t) => t.id.equals(rowId)))
            .getSingleOrNull();
        return r == null ? null : _LocalRowMeta(r.updatedAt.toUtc(), r.syncStatus);
      default:
        return null;
    }
  }

  Future<void> _upsertRemoteRow({
    required String tableName,
    required Map<String, dynamic> raw,
    required SyncStatus syncStatus,
    required DateTime lastSyncedAtUtc,
  }) async {
    switch (tableName) {
      case 'profiles':
        await into(profiles).insertOnConflictUpdate(
          SyncTableMapper.profileFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'wallets':
        await into(wallets).insertOnConflictUpdate(
          SyncTableMapper.walletFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'categories':
        await into(categories).insertOnConflictUpdate(
          SyncTableMapper.categoryFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'recurring_rules':
        await into(recurringRules).insertOnConflictUpdate(
          SyncTableMapper.recurringRuleFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'transactions':
        await into(transactions).insertOnConflictUpdate(
          SyncTableMapper.transactionFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'budgets':
        await into(budgets).insertOnConflictUpdate(
          SyncTableMapper.budgetFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'saving_goals':
        await into(savingGoals).insertOnConflictUpdate(
          SyncTableMapper.savingGoalFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'saving_goal_contributions':
        await into(savingGoalContributions).insertOnConflictUpdate(
          SyncTableMapper.savingGoalContributionFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'split_bills':
        await into(splitBills).insertOnConflictUpdate(
          SyncTableMapper.splitBillFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'split_bill_participants':
        await into(splitBillParticipants).insertOnConflictUpdate(
          SyncTableMapper.splitBillParticipantFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
      case 'ai_chat_messages':
        await into(aiChatMessages).insertOnConflictUpdate(
          SyncTableMapper.aiChatMessageFromSupabaseJson(
            raw,
            syncStatus: syncStatus,
            lastSyncedAtUtc: lastSyncedAtUtc,
          ),
        );
    }
  }

  Future<void> _upsertConflictSoftDeletedChild({
    required String tableName,
    required Map<String, dynamic> raw,
    required DateTime deletedAtUtc,
    required DateTime syncedAtUtc,
  }) async {
    final safeMap = Map<String, dynamic>.from(raw)
      ..['deleted_at'] = SyncTableMapper.formatUtcIso(deletedAtUtc);
    await _upsertRemoteRow(
      tableName: tableName,
      raw: safeMap,
      syncStatus: SyncStatus.conflict,
      lastSyncedAtUtc: syncedAtUtc,
    );
  }

  Future<_ParentIntegrityResult> _checkRequiredParents({
    required String tableName,
    required Map<String, dynamic> raw,
  }) async {
    switch (tableName) {
      case 'recurring_rules':
        final walletRes = await _checkParentRow(
          'wallets',
          raw['wallet_id'] as String?,
        );
        if (!walletRes.isValid) return walletRes;
        return _checkParentRow('categories', raw['category_id'] as String?);
      case 'transactions':
        final walletRes = await _checkParentRow(
          'wallets',
          raw['wallet_id'] as String?,
        );
        if (!walletRes.isValid) return walletRes;
        if (raw['type'] == 'transfer') {
          return _checkParentRow('wallets', raw['to_wallet_id'] as String?);
        }
        return _checkParentRow('categories', raw['category_id'] as String?);
      case 'budgets':
        return _checkParentRow('categories', raw['category_id'] as String?);
      case 'saving_goal_contributions':
        return _checkParentRow('saving_goals', raw['goal_id'] as String?);
      case 'split_bill_participants':
        return _checkParentRow('split_bills', raw['split_bill_id'] as String?);
      default:
        return const _ParentIntegrityResult.valid();
    }
  }

  Future<_ParentIntegrityResult> _checkParentRow(
    String parentTable,
    String? parentId,
  ) async {
    if (parentId == null || parentId.isEmpty) {
      return const _ParentIntegrityResult.missing();
    }
    switch (parentTable) {
      case 'wallets':
        final p = await (select(wallets)..where((t) => t.id.equals(parentId)))
            .getSingleOrNull();
        if (p == null) return const _ParentIntegrityResult.missing();
        if (p.deletedAt != null) {
          return _ParentIntegrityResult.softDeleted(p.deletedAt!.toUtc());
        }
        return const _ParentIntegrityResult.valid();
      case 'categories':
        final p = await (select(categories)..where((t) => t.id.equals(parentId)))
            .getSingleOrNull();
        if (p == null) return const _ParentIntegrityResult.missing();
        if (p.deletedAt != null) {
          return _ParentIntegrityResult.softDeleted(p.deletedAt!.toUtc());
        }
        return const _ParentIntegrityResult.valid();
      case 'saving_goals':
        final p = await (select(savingGoals)..where((t) => t.id.equals(parentId)))
            .getSingleOrNull();
        if (p == null) return const _ParentIntegrityResult.missing();
        if (p.deletedAt != null) {
          return _ParentIntegrityResult.softDeleted(p.deletedAt!.toUtc());
        }
        return const _ParentIntegrityResult.valid();
      case 'split_bills':
        final p = await (select(splitBills)..where((t) => t.id.equals(parentId)))
            .getSingleOrNull();
        if (p == null) return const _ParentIntegrityResult.missing();
        if (p.deletedAt != null) {
          return _ParentIntegrityResult.softDeleted(p.deletedAt!.toUtc());
        }
        return const _ParentIntegrityResult.valid();
      default:
        return const _ParentIntegrityResult.valid();
    }
  }

  /// Khi bản ghi cha bị xóa mềm từ server thắng LWW, đánh dấu `conflict` các con local `pending` đang active.
  Future<int> _markPendingActiveChildrenConflict({
    required String parentTable,
    required String parentId,
  }) async {
    var count = 0;
    switch (parentTable) {
      case 'wallets':
        count += await (update(recurringRules)
              ..where(
                (t) =>
                    t.walletId.equals(parentId) &
                    t.deletedAt.isNull() &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .write(
          const RecurringRulesCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
        count += await (update(transactions)
              ..where(
                (t) =>
                    (t.walletId.equals(parentId) |
                        t.toWalletId.equals(parentId)) &
                    t.deletedAt.isNull() &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .write(
          const TransactionsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'categories':
        count += await (update(recurringRules)
              ..where(
                (t) =>
                    t.categoryId.equals(parentId) &
                    t.deletedAt.isNull() &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .write(
          const RecurringRulesCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
        count += await (update(transactions)
              ..where(
                (t) =>
                    t.categoryId.equals(parentId) &
                    t.deletedAt.isNull() &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .write(
          const TransactionsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
        count += await (update(budgets)
              ..where(
                (t) =>
                    t.categoryId.equals(parentId) &
                    t.deletedAt.isNull() &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .write(
          const BudgetsCompanion(syncStatus: Value(SyncStatus.conflict)),
        );
      case 'saving_goals':
        count += await (update(savingGoalContributions)
              ..where(
                (t) =>
                    t.goalId.equals(parentId) &
                    t.deletedAt.isNull() &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .write(
          const SavingGoalContributionsCompanion(
            syncStatus: Value(SyncStatus.conflict),
          ),
        );
      case 'split_bills':
        count += await (update(splitBillParticipants)
              ..where(
                (t) =>
                    t.splitBillId.equals(parentId) &
                    t.deletedAt.isNull() &
                    t.syncStatus.equalsValue(SyncStatus.pending),
              ))
            .write(
          const SplitBillParticipantsCompanion(
            syncStatus: Value(SyncStatus.conflict),
          ),
        );
    }
    return count;
  }
}

class _LocalRowMeta {
  const _LocalRowMeta(this.updatedAtUtc, this.syncStatus);
  final DateTime updatedAtUtc;
  final SyncStatus syncStatus;
}

class _ParentIntegrityResult {
  const _ParentIntegrityResult.valid()
      : isValid = true,
        softDeletedParentAt = null;

  const _ParentIntegrityResult.missing()
      : isValid = false,
        softDeletedParentAt = null;

  const _ParentIntegrityResult.softDeleted(this.softDeletedParentAt)
      : isValid = false;

  final bool isValid;
  final DateTime? softDeletedParentAt;
}

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/sync_columns.dart';

/// Định nghĩa thứ tự phụ thuộc 11 bảng đồng bộ và chuyển đổi dữ liệu Drift <-> Supabase JSON.
abstract final class SyncTableMapper {
  /// Thứ tự đẩy/kéo chuẩn cha -> con bảo toàn toàn vẹn khóa ngoại.
  static const List<String> syncOrder = [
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
  ];

  /// Thứ tự xóa ngược con -> cha khi dọn dữ liệu đăng xuất với `PRAGMA foreign_keys = ON`.
  static const List<String> clearOrder = [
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
  ];

  static String formatUtcIso(DateTime value) => value.toUtc().toIso8601String();

  static DateTime parseUtcDateTime(dynamic value) {
    if (value is DateTime) return value.toUtc();
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.parse(value.trim()).toUtc();
    }
    throw FormatException('Invalid UTC timestamp: $value');
  }

  static DateTime? parseNullableUtcDateTime(dynamic value) {
    if (value == null) return null;
    if (value is String && value.trim().isEmpty) return null;
    return parseUtcDateTime(value);
  }

  static String formatPostgresDate(DateTime value) {
    final utc = value.toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parsePostgresDate(dynamic value) {
    if (value is DateTime) {
      final utc = value.toUtc();
      return DateTime.utc(utc.year, utc.month, utc.day);
    }
    if (value is String && value.trim().isNotEmpty) {
      final trimmed = value.trim();
      final dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
      if (dateOnly != null) {
        return DateTime.utc(
          int.parse(dateOnly.group(1)!),
          int.parse(dateOnly.group(2)!),
          int.parse(dateOnly.group(3)!),
        );
      }
      final parsed = DateTime.parse(trimmed).toUtc();
      return DateTime.utc(parsed.year, parsed.month, parsed.day);
    }
    throw FormatException('Invalid PostgreSQL DATE value: $value');
  }

  static List<int> parseAlertThresholds(dynamic value) {
    if (value == null) return const [80, 100];
    if (value is List) {
      final parsed = value.whereType<num>().map((e) => e.toInt()).toList();
      return parsed.isEmpty ? const [80, 100] : parsed;
    }
    if (value is String && value.trim().isNotEmpty) {
      final decoded = jsonDecode(value);
      if (decoded is List) {
        final parsed = decoded.whereType<num>().map((e) => e.toInt()).toList();
        return parsed.isEmpty ? const [80, 100] : parsed;
      }
    }
    return const [80, 100];
  }

  static int parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static bool parseBool(dynamic value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      if (value.toLowerCase() == 'true' || value == '1') return true;
      if (value.toLowerCase() == 'false' || value == '0') return false;
    }
    return fallback;
  }

  static bool shouldSyncCategoryRow(Category row) => !row.isDefault;

  static bool shouldApplyRemoteCategory(Map<String, dynamic> json) {
    final isDefault = parseBool(json['is_default'], fallback: false);
    final userId = json['user_id'] as String?;
    return !isDefault && userId != null && userId.isNotEmpty;
  }

  static Map<String, dynamic> profileToSupabaseJson(Profile row) {
    return {
      'id': row.id,
      'display_name': row.displayName,
      'currency': row.currency,
      'locale': row.locale,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static ProfilesCompanion profileFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return ProfilesCompanion.insert(
      id: json['id'] as String,
      displayName: Value(json['display_name'] as String?),
      currency: Value((json['currency'] as String?) ?? 'VND'),
      locale: Value((json['locale'] as String?) ?? 'vi_VN'),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> walletToSupabaseJson(Wallet row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'name': row.name,
      'type': row.type,
      'initial_balance': row.initialBalance,
      'color': row.color,
      'icon': row.icon,
      'is_archived': row.isArchived,
      'sort_order': row.sortOrder,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static WalletsCompanion walletFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return WalletsCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      name: json['name'] as String,
      type: json['type'] as String,
      initialBalance: Value(parseInt(json['initial_balance'])),
      color: json['color'] as String,
      icon: json['icon'] as String,
      isArchived: Value(parseBool(json['is_archived'])),
      sortOrder: Value(parseInt(json['sort_order'])),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> categoryToSupabaseJson(Category row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'name': row.name,
      'type': row.type,
      'icon': row.icon,
      'color': row.color,
      'is_default': row.isDefault,
      'is_archived': row.isArchived,
      'sort_order': row.sortOrder,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static CategoriesCompanion categoryFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return CategoriesCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      name: json['name'] as String,
      type: json['type'] as String,
      icon: json['icon'] as String,
      color: json['color'] as String,
      isDefault: Value(parseBool(json['is_default'])),
      isArchived: Value(parseBool(json['is_archived'])),
      sortOrder: Value(parseInt(json['sort_order'])),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> recurringRuleToSupabaseJson(RecurringRule row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'type': row.type,
      'amount': row.amount,
      'wallet_id': row.walletId,
      'category_id': row.categoryId,
      'note': row.note,
      'frequency': row.frequency,
      'interval': row.interval,
      'start_date': formatUtcIso(row.startDate),
      'end_date': row.endDate == null ? null : formatUtcIso(row.endDate!),
      'next_run_at': formatUtcIso(row.nextRunAt),
      'is_active': row.isActive,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static RecurringRulesCompanion recurringRuleFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return RecurringRulesCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      type: json['type'] as String,
      amount: parseInt(json['amount']),
      walletId: json['wallet_id'] as String,
      categoryId: json['category_id'] as String,
      note: Value(json['note'] as String?),
      frequency: json['frequency'] as String,
      interval: Value(parseInt(json['interval'], fallback: 1)),
      startDate: parseUtcDateTime(json['start_date']),
      endDate: Value(parseNullableUtcDateTime(json['end_date'])),
      nextRunAt: parseUtcDateTime(json['next_run_at']),
      isActive: Value(parseBool(json['is_active'], fallback: true)),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> transactionToSupabaseJson(Transaction row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'type': row.type,
      'amount': row.amount,
      'wallet_id': row.walletId,
      'to_wallet_id': row.toWalletId,
      'category_id': row.categoryId,
      'note': row.note,
      'occurred_at': formatUtcIso(row.occurredAt),
      'attachment_path': row.attachmentPath,
      'source': row.source,
      'recurring_rule_id': row.recurringRuleId,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static TransactionsCompanion transactionFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return TransactionsCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      type: json['type'] as String,
      amount: parseInt(json['amount']),
      walletId: json['wallet_id'] as String,
      toWalletId: Value(json['to_wallet_id'] as String?),
      categoryId: Value(json['category_id'] as String?),
      note: Value(json['note'] as String?),
      occurredAt: parseUtcDateTime(json['occurred_at']),
      attachmentPath: Value(json['attachment_path'] as String?),
      source: Value((json['source'] as String?) ?? 'manual'),
      recurringRuleId: Value(json['recurring_rule_id'] as String?),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> budgetToSupabaseJson(Budget row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'category_id': row.categoryId,
      'amount_limit': row.amountLimit,
      'period': row.period,
      'start_month': formatPostgresDate(row.startMonth),
      'alert_thresholds': row.alertThresholds,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static BudgetsCompanion budgetFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return BudgetsCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      categoryId: json['category_id'] as String,
      amountLimit: parseInt(json['amount_limit']),
      period: Value((json['period'] as String?) ?? 'monthly'),
      startMonth: parsePostgresDate(json['start_month']),
      alertThresholds: Value(parseAlertThresholds(json['alert_thresholds'])),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> savingGoalToSupabaseJson(SavingGoal row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'name': row.name,
      'target_amount': row.targetAmount,
      'current_amount': row.currentAmount,
      'target_date':
          row.targetDate == null ? null : formatUtcIso(row.targetDate!),
      'icon': row.icon,
      'color': row.color,
      'is_completed': row.isCompleted,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static SavingGoalsCompanion savingGoalFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return SavingGoalsCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      name: json['name'] as String,
      targetAmount: parseInt(json['target_amount']),
      currentAmount: Value(parseInt(json['current_amount'])),
      targetDate: Value(parseNullableUtcDateTime(json['target_date'])),
      icon: json['icon'] as String,
      color: json['color'] as String,
      isCompleted: Value(parseBool(json['is_completed'])),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> savingGoalContributionToSupabaseJson(
    SavingGoalContribution row,
  ) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'goal_id': row.goalId,
      'wallet_id': row.walletId,
      'amount': row.amount,
      'contributed_at': formatUtcIso(row.contributedAt),
      'note': row.note,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static SavingGoalContributionsCompanion savingGoalContributionFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return SavingGoalContributionsCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      goalId: json['goal_id'] as String,
      walletId: Value(json['wallet_id'] as String?),
      amount: parseInt(json['amount']),
      contributedAt: parseUtcDateTime(json['contributed_at']),
      note: Value(json['note'] as String?),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> splitBillToSupabaseJson(SplitBill row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'title': row.title,
      'total_amount': row.totalAmount,
      'occurred_at': formatUtcIso(row.occurredAt),
      'note': row.note,
      'transaction_id': row.transactionId,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static SplitBillsCompanion splitBillFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return SplitBillsCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      title: json['title'] as String,
      totalAmount: parseInt(json['total_amount']),
      occurredAt: parseUtcDateTime(json['occurred_at']),
      note: Value(json['note'] as String?),
      transactionId: Value(json['transaction_id'] as String?),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> splitBillParticipantToSupabaseJson(
    SplitBillParticipant row,
  ) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'split_bill_id': row.splitBillId,
      'name': row.name,
      'share_amount': row.shareAmount,
      'is_paid': row.isPaid,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static SplitBillParticipantsCompanion splitBillParticipantFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return SplitBillParticipantsCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      splitBillId: json['split_bill_id'] as String,
      name: json['name'] as String,
      shareAmount: parseInt(json['share_amount']),
      isPaid: Value(parseBool(json['is_paid'])),
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }

  static Map<String, dynamic> aiChatMessageToSupabaseJson(AiChatMessage row) {
    return {
      'id': row.id,
      'user_id': row.userId,
      'role': row.role,
      'content': row.content,
      'created_at': formatUtcIso(row.createdAt),
      'updated_at': formatUtcIso(row.updatedAt),
      'deleted_at':
          row.deletedAt == null ? null : formatUtcIso(row.deletedAt!),
    };
  }

  static AiChatMessagesCompanion aiChatMessageFromSupabaseJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
    DateTime? lastSyncedAtUtc,
  }) {
    return AiChatMessagesCompanion.insert(
      id: json['id'] as String,
      userId: Value(json['user_id'] as String?),
      role: json['role'] as String,
      content: json['content'] as String,
      createdAt: Value(parseUtcDateTime(json['created_at'])),
      updatedAt: Value(parseUtcDateTime(json['updated_at'])),
      deletedAt: Value(parseNullableUtcDateTime(json['deleted_at'])),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(lastSyncedAtUtc?.toUtc()),
    );
  }
}

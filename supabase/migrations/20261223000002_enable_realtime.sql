-- SpendWise Realtime Migration (PostgreSQL / Supabase)
-- Version: 1.0.1 | Date: 2026-12-23
-- Bật publication supabase_realtime theo cách idempotent cho 11 bảng đồng bộ.

DO $$
DECLARE
  tbl TEXT;
  sync_tables TEXT[] := ARRAY[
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
    'ai_chat_messages'
  ];
BEGIN
  FOREACH tbl IN ARRAY sync_tables LOOP
    IF NOT EXISTS (
      SELECT 1
      FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = tbl
    ) THEN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', tbl);
    END IF;
  END LOOP;
END;
$$;

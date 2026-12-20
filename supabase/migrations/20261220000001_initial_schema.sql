-- SpendWise Initial Schema Migration (PostgreSQL / Supabase)
-- Version: 1.0.0 | Date: 2026-12-20
-- Lưu ý: Không chứa URL hoặc API key Supabase.

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================================
-- 1. Trigger function tự động cập nhật cột updated_at
-- ============================================================================
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

-- ============================================================================
-- 2. Bảng profiles (id = auth.users.id)
-- ============================================================================
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT,
  currency TEXT NOT NULL DEFAULT 'VND',
  locale TEXT NOT NULL DEFAULT 'vi_VN',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 3. Bảng wallets
-- ============================================================================
CREATE TABLE public.wallets (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('cash', 'bank', 'e_wallet')),
  initial_balance BIGINT NOT NULL DEFAULT 0,
  color TEXT NOT NULL,
  icon TEXT NOT NULL,
  is_archived BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_wallets_user_id ON public.wallets(user_id);

CREATE TRIGGER trg_wallets_updated_at
  BEFORE UPDATE ON public.wallets
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 4. Bảng categories (user_id NULL = danh mục mặc định hệ thống)
-- ============================================================================
CREATE TABLE public.categories (
  id UUID PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  icon TEXT NOT NULL,
  color TEXT NOT NULL,
  is_default BOOLEAN NOT NULL DEFAULT FALSE,
  is_archived BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  CONSTRAINT chk_categories_default_owner CHECK (
    (is_default = TRUE AND user_id IS NULL) OR
    (is_default = FALSE AND user_id IS NOT NULL)
  )
);

CREATE INDEX idx_categories_user_id ON public.categories(user_id);

CREATE TRIGGER trg_categories_updated_at
  BEFORE UPDATE ON public.categories
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 5. Bảng recurring_rules (tạo trước transactions để tham chiếu khóa ngoại)
-- ============================================================================
CREATE TABLE public.recurring_rules (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  wallet_id UUID NOT NULL REFERENCES public.wallets(id) ON DELETE RESTRICT,
  category_id UUID NOT NULL REFERENCES public.categories(id) ON DELETE RESTRICT,
  note TEXT,
  frequency TEXT NOT NULL CHECK (frequency IN ('daily', 'weekly', 'monthly')),
  "interval" INTEGER NOT NULL DEFAULT 1 CHECK ("interval" > 0),
  start_date TIMESTAMPTZ NOT NULL,
  end_date TIMESTAMPTZ,
  next_run_at TIMESTAMPTZ NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_recurring_rules_user_id ON public.recurring_rules(user_id);
CREATE INDEX idx_recurring_rules_wallet_id ON public.recurring_rules(wallet_id);
CREATE INDEX idx_recurring_rules_category_id ON public.recurring_rules(category_id);

CREATE TRIGGER trg_recurring_rules_updated_at
  BEFORE UPDATE ON public.recurring_rules
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 6. Bảng transactions
-- ============================================================================
CREATE TABLE public.transactions (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
  amount BIGINT NOT NULL CHECK (amount > 0),
  wallet_id UUID NOT NULL REFERENCES public.wallets(id) ON DELETE RESTRICT,
  to_wallet_id UUID REFERENCES public.wallets(id) ON DELETE RESTRICT,
  category_id UUID REFERENCES public.categories(id) ON DELETE RESTRICT,
  note TEXT,
  occurred_at TIMESTAMPTZ NOT NULL,
  attachment_path TEXT,
  source TEXT NOT NULL DEFAULT 'manual'
    CHECK (source IN ('manual', 'ocr', 'nlp', 'recurring', 'voice')),
  recurring_rule_id UUID REFERENCES public.recurring_rules(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ,
  CONSTRAINT chk_transactions_type_relations CHECK (
    (
      type = 'transfer'
      AND to_wallet_id IS NOT NULL
      AND to_wallet_id <> wallet_id
      AND category_id IS NULL
    )
    OR
    (
      type IN ('income', 'expense')
      AND category_id IS NOT NULL
      AND to_wallet_id IS NULL
    )
  )
);

CREATE INDEX idx_transactions_user_id ON public.transactions(user_id);
CREATE INDEX idx_transactions_occurred_at ON public.transactions(occurred_at DESC);
CREATE INDEX idx_transactions_wallet_id ON public.transactions(wallet_id);
CREATE INDEX idx_transactions_category_id ON public.transactions(category_id);
CREATE INDEX idx_transactions_user_occurred
  ON public.transactions(user_id, occurred_at DESC);

CREATE TRIGGER trg_transactions_updated_at
  BEFORE UPDATE ON public.transactions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 7. Bảng budgets
-- ============================================================================
CREATE TABLE public.budgets (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  category_id UUID NOT NULL REFERENCES public.categories(id) ON DELETE RESTRICT,
  amount_limit BIGINT NOT NULL CHECK (amount_limit > 0),
  period TEXT NOT NULL DEFAULT 'monthly' CHECK (period IN ('monthly')),
  start_month DATE NOT NULL,
  alert_thresholds JSONB NOT NULL DEFAULT '[80, 100]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_budgets_user_id ON public.budgets(user_id);
CREATE INDEX idx_budgets_category_id ON public.budgets(category_id);

CREATE TRIGGER trg_budgets_updated_at
  BEFORE UPDATE ON public.budgets
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 8. Bảng saving_goals & saving_goal_contributions
-- ============================================================================
CREATE TABLE public.saving_goals (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  target_amount BIGINT NOT NULL CHECK (target_amount > 0),
  current_amount BIGINT NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
  target_date TIMESTAMPTZ,
  icon TEXT NOT NULL,
  color TEXT NOT NULL,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_saving_goals_user_id ON public.saving_goals(user_id);

CREATE TRIGGER trg_saving_goals_updated_at
  BEFORE UPDATE ON public.saving_goals
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.saving_goal_contributions (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  goal_id UUID NOT NULL REFERENCES public.saving_goals(id) ON DELETE CASCADE,
  wallet_id UUID REFERENCES public.wallets(id) ON DELETE SET NULL,
  amount BIGINT NOT NULL CHECK (amount > 0),
  contributed_at TIMESTAMPTZ NOT NULL,
  note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_goal_contributions_user_id ON public.saving_goal_contributions(user_id);
CREATE INDEX idx_goal_contributions_goal_id ON public.saving_goal_contributions(goal_id);
CREATE INDEX idx_goal_contributions_wallet_id ON public.saving_goal_contributions(wallet_id);

CREATE TRIGGER trg_saving_goal_contributions_updated_at
  BEFORE UPDATE ON public.saving_goal_contributions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 9. Bảng split_bills & split_bill_participants
-- ============================================================================
CREATE TABLE public.split_bills (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  total_amount BIGINT NOT NULL CHECK (total_amount > 0),
  occurred_at TIMESTAMPTZ NOT NULL,
  note TEXT,
  transaction_id UUID REFERENCES public.transactions(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_split_bills_user_id ON public.split_bills(user_id);
CREATE INDEX idx_split_bills_occurred_at ON public.split_bills(occurred_at DESC);

CREATE TRIGGER trg_split_bills_updated_at
  BEFORE UPDATE ON public.split_bills
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.split_bill_participants (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  split_bill_id UUID NOT NULL REFERENCES public.split_bills(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  share_amount BIGINT NOT NULL CHECK (share_amount > 0),
  is_paid BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_split_bill_participants_user_id ON public.split_bill_participants(user_id);
CREATE INDEX idx_split_bill_participants_bill_id ON public.split_bill_participants(split_bill_id);

CREATE TRIGGER trg_split_bill_participants_updated_at
  BEFORE UPDATE ON public.split_bill_participants
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 10. Bảng ai_chat_messages
-- ============================================================================
CREATE TABLE public.ai_chat_messages (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_ai_chat_messages_user_id ON public.ai_chat_messages(user_id);
CREATE INDEX idx_ai_chat_messages_created_at ON public.ai_chat_messages(created_at);

CREATE TRIGGER trg_ai_chat_messages_updated_at
  BEFORE UPDATE ON public.ai_chat_messages
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 11. Row Level Security (RLS) & Policies
-- ============================================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recurring_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saving_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saving_goal_contributions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.split_bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.split_bill_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_chat_messages ENABLE ROW LEVEL SECURITY;

-- profiles: mỗi user chỉ thao tác hồ sơ của chính mình
CREATE POLICY "profiles_select_own" ON public.profiles
  FOR SELECT USING (id = auth.uid());
CREATE POLICY "profiles_insert_own" ON public.profiles
  FOR INSERT WITH CHECK (id = auth.uid());
CREATE POLICY "profiles_update_own" ON public.profiles
  FOR UPDATE USING (id = auth.uid()) WITH CHECK (id = auth.uid());
CREATE POLICY "profiles_delete_own" ON public.profiles
  FOR DELETE USING (id = auth.uid());

-- categories: đọc danh mục mặc định (user_id IS NULL) hoặc của mình; ghi chỉ danh mục của mình
CREATE POLICY "categories_select_default_or_own" ON public.categories
  FOR SELECT USING (user_id IS NULL OR user_id = auth.uid());
CREATE POLICY "categories_insert_own" ON public.categories
  FOR INSERT WITH CHECK (user_id = auth.uid() AND is_default = FALSE);
CREATE POLICY "categories_update_own" ON public.categories
  FOR UPDATE USING (user_id = auth.uid() AND is_default = FALSE)
  WITH CHECK (user_id = auth.uid() AND is_default = FALSE);
CREATE POLICY "categories_delete_own" ON public.categories
  FOR DELETE USING (user_id = auth.uid() AND is_default = FALSE);

-- wallets
CREATE POLICY "wallets_select_own" ON public.wallets
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "wallets_insert_own" ON public.wallets
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "wallets_update_own" ON public.wallets
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "wallets_delete_own" ON public.wallets
  FOR DELETE USING (user_id = auth.uid());

-- recurring_rules
CREATE POLICY "recurring_rules_select_own" ON public.recurring_rules
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "recurring_rules_insert_own" ON public.recurring_rules
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "recurring_rules_update_own" ON public.recurring_rules
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "recurring_rules_delete_own" ON public.recurring_rules
  FOR DELETE USING (user_id = auth.uid());

-- transactions
CREATE POLICY "transactions_select_own" ON public.transactions
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "transactions_insert_own" ON public.transactions
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "transactions_update_own" ON public.transactions
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "transactions_delete_own" ON public.transactions
  FOR DELETE USING (user_id = auth.uid());

-- budgets
CREATE POLICY "budgets_select_own" ON public.budgets
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "budgets_insert_own" ON public.budgets
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "budgets_update_own" ON public.budgets
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "budgets_delete_own" ON public.budgets
  FOR DELETE USING (user_id = auth.uid());

-- saving_goals
CREATE POLICY "saving_goals_select_own" ON public.saving_goals
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "saving_goals_insert_own" ON public.saving_goals
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "saving_goals_update_own" ON public.saving_goals
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "saving_goals_delete_own" ON public.saving_goals
  FOR DELETE USING (user_id = auth.uid());

-- saving_goal_contributions
CREATE POLICY "saving_goal_contributions_select_own" ON public.saving_goal_contributions
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "saving_goal_contributions_insert_own" ON public.saving_goal_contributions
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "saving_goal_contributions_update_own" ON public.saving_goal_contributions
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "saving_goal_contributions_delete_own" ON public.saving_goal_contributions
  FOR DELETE USING (user_id = auth.uid());

-- split_bills
CREATE POLICY "split_bills_select_own" ON public.split_bills
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "split_bills_insert_own" ON public.split_bills
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "split_bills_update_own" ON public.split_bills
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "split_bills_delete_own" ON public.split_bills
  FOR DELETE USING (user_id = auth.uid());

-- split_bill_participants
CREATE POLICY "split_bill_participants_select_own" ON public.split_bill_participants
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "split_bill_participants_insert_own" ON public.split_bill_participants
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "split_bill_participants_update_own" ON public.split_bill_participants
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "split_bill_participants_delete_own" ON public.split_bill_participants
  FOR DELETE USING (user_id = auth.uid());

-- ai_chat_messages
CREATE POLICY "ai_chat_messages_select_own" ON public.ai_chat_messages
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "ai_chat_messages_insert_own" ON public.ai_chat_messages
  FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "ai_chat_messages_update_own" ON public.ai_chat_messages
  FOR UPDATE USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "ai_chat_messages_delete_own" ON public.ai_chat_messages
  FOR DELETE USING (user_id = auth.uid());

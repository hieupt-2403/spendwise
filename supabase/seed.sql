-- Seed 11 danh mục mặc định khớp với design-system/spendwise/MASTER.md (Mục 7.2) và specs/010-wallets-categories
-- UUID cố định để đồng bộ nhất quán giữa local Drift DB và Supabase.

INSERT INTO public.categories (
  id,
  user_id,
  name,
  type,
  icon,
  color,
  is_default,
  is_archived,
  sort_order
) VALUES
  ('00000000-0000-4000-8000-000000000001', NULL, 'Ăn uống', 'expense', 'restaurant', '#C2410C', TRUE, FALSE, 1),
  ('00000000-0000-4000-8000-000000000002', NULL, 'Di chuyển', 'expense', 'directions_car', '#0369A1', TRUE, FALSE, 2),
  ('00000000-0000-4000-8000-000000000003', NULL, 'Mua sắm', 'expense', 'shopping_bag', '#DB2777', TRUE, FALSE, 3),
  ('00000000-0000-4000-8000-000000000004', NULL, 'Hóa đơn', 'expense', 'receipt_long', '#4F46E5', TRUE, FALSE, 4),
  ('00000000-0000-4000-8000-000000000005', NULL, 'Giải trí', 'expense', 'sports_esports', '#7C3AED', TRUE, FALSE, 5),
  ('00000000-0000-4000-8000-000000000006', NULL, 'Sức khỏe', 'expense', 'medical_services', '#DC2626', TRUE, FALSE, 6),
  ('00000000-0000-4000-8000-000000000007', NULL, 'Giáo dục', 'expense', 'school', '#0F766E', TRUE, FALSE, 7),
  ('00000000-0000-4000-8000-000000000008', NULL, 'Lương', 'income', 'payments', '#15803D', TRUE, FALSE, 8),
  ('00000000-0000-4000-8000-000000000009', NULL, 'Thưởng', 'income', 'redeem', '#A16207', TRUE, FALSE, 9),
  ('00000000-0000-4000-8000-000000000010', NULL, 'Khác', 'expense', 'category', '#475569', TRUE, FALSE, 10),
  ('00000000-0000-4000-8000-000000000011', NULL, 'Khác', 'income', 'category', '#475569', TRUE, FALSE, 11)
ON CONFLICT (id) DO NOTHING;

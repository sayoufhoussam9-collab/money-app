-- Fix for "Sync failed" (permission denied, code 42501).
-- Paste this in Supabase > SQL Editor and press Run. Safe to run again.
grant select, insert, update, delete on public.transactions, public.budgets, public.recurring_rules to authenticated;
grant select, insert, update, delete on public.transactions, public.budgets, public.recurring_rules to service_role;

-- Adds the cloud table for categories (your own ones, and changes to the ready ones).
-- Paste this in Supabase > SQL Editor and press Run. Safe to run again.
create table if not exists public.categories (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id text not null,
  type smallint not null,
  name text,
  icon text,
  color bigint,
  updated_at bigint not null,
  deleted boolean not null default false,
  synced_at timestamptz not null default clock_timestamp(),
  primary key (user_id, id)
);
create index if not exists categories_user_synced on public.categories (user_id, synced_at);
drop trigger if exists set_synced_at on public.categories;
create trigger set_synced_at before insert or update on public.categories for each row execute function public.set_synced_at();
revoke all on public.categories from anon;
grant select, insert, update, delete on public.categories to authenticated, service_role;
alter table public.categories enable row level security;
drop policy if exists "own rows" on public.categories;
create policy "own rows" on public.categories for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- Money App cloud tables. Paste all of this in Supabase > SQL Editor and press Run.
-- Safe to run again.

-- synced_at is set by the server on every change; phones download rows changed since their last sync.
create or replace function public.set_synced_at() returns trigger
language plpgsql as $$
begin
  new.synced_at := clock_timestamp();
  return new;
end $$;

create table if not exists public.transactions (
  uid uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type smallint not null,
  amount_cents bigint not null,
  category_id text not null,
  note text,
  date timestamptz not null,
  updated_at bigint not null,
  deleted boolean not null default false,
  synced_at timestamptz not null default clock_timestamp()
);

create table if not exists public.budgets (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  category_id text not null,
  limit_cents bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false,
  synced_at timestamptz not null default clock_timestamp(),
  primary key (user_id, category_id)
);

create table if not exists public.recurring_rules (
  uid uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type smallint not null,
  amount_cents bigint not null,
  category_id text not null,
  note text,
  frequency smallint not null,
  start_date timestamptz not null,
  next_date timestamptz not null,
  updated_at bigint not null,
  deleted boolean not null default false,
  synced_at timestamptz not null default clock_timestamp()
);

-- Category changes: your own categories, and edits of the ready ones (id like 'food').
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

do $$
declare t text;
begin
  foreach t in array array['transactions', 'budgets', 'recurring_rules', 'categories'] loop
    execute format('create index if not exists %I on public.%I (user_id, synced_at)', t || '_user_synced', t);
    execute format('drop trigger if exists set_synced_at on public.%I', t);
    execute format('create trigger set_synced_at before insert or update on public.%I for each row execute function public.set_synced_at()', t);
    -- New Supabase projects no longer give apps access to new tables by default.
    -- Only logged-in users may use them; RLS below limits them to their own rows.
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to service_role', t);
    -- Row Level Security: each person can only see and change their own rows.
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "own rows" on public.%I', t);
    execute format('create policy "own rows" on public.%I for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)', t);
  end loop;
end $$;

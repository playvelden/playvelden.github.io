-- Nur in einem neuen Supabase-Projekt ausführen.
begin;
create table public.velden_state (
  user_id uuid not null references auth.users(id) on delete cascade,
  item text not null check (item in ('fav','name','best','history','plays','puzzleBest')),
  value jsonb not null check (octet_length(value::text) < 65536),
  primary key(user_id,item)
);
alter table public.velden_state enable row level security;
revoke all on public.velden_state from anon, authenticated;
grant select, insert, update, delete on public.velden_state to authenticated;
create policy own_state on public.velden_state for all to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id);
create table public.velden_admins (user_id uuid primary key references auth.users(id) on delete cascade);
alter table public.velden_admins enable row level security;
revoke all on public.velden_admins from anon, authenticated;
grant select on public.velden_admins to authenticated;
create policy own_admin on public.velden_admins for select to authenticated using (auth.uid()=user_id);
create table public.velden_games (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 80),
  category text not null check (category in ('Arcade','Puzzle','Action','Adventure','Horror','Racing','Simulation','Sport','Strategie','Tycoon','Jump & Run','Sonstige')),
  description text not null check (char_length(description) between 1 and 2000),
  html text not null check (octet_length(html) between 1 and 2000000),
  owner uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.velden_games enable row level security;
revoke all on public.velden_games from anon,authenticated;
grant select on public.velden_games to anon,authenticated;
grant insert, update, delete on public.velden_games to authenticated;
create policy read_games on public.velden_games for select to anon,authenticated using (true);
create policy admin_insert on public.velden_games for insert to authenticated with check (owner=auth.uid() and exists(select 1 from public.velden_admins a where a.user_id=auth.uid()));
create policy admin_edit on public.velden_games for update to authenticated using (owner=auth.uid() and exists(select 1 from public.velden_admins a where a.user_id=auth.uid())) with check (owner=auth.uid() and exists(select 1 from public.velden_admins a where a.user_id=auth.uid()));
create policy admin_delete on public.velden_games for delete to authenticated using (owner=auth.uid() and exists(select 1 from public.velden_admins a where a.user_id=auth.uid()));
commit;
-- Admin nach Registrierung über SQL Editor freischalten:
-- insert into public.velden_admins(user_id) values ('UUID_AUS_AUTH_USERS');

-- VELDEN game wishes: authenticated submission, private inbox, moderation and rate limit.
create table public.game_wishes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  sender_name text not null check (char_length(btrim(sender_name)) between 1 and 50),
  title text not null check (char_length(btrim(title)) between 3 and 80),
  message text not null check (char_length(btrim(message)) between 10 and 1000),
  status text not null default 'new' check (status in ('new','reviewed','planned','implemented','declined')),
  created_at timestamptz not null default now()
);
create index game_wishes_user_created_idx on public.game_wishes(user_id, created_at desc);
create index game_wishes_created_idx on public.game_wishes(created_at desc, id);
create index game_wishes_status_created_idx on public.game_wishes(status, created_at desc, id);

alter table public.game_wishes enable row level security;
revoke all on public.game_wishes from public, anon, authenticated;
grant select on public.game_wishes to authenticated;
grant insert(sender_name,title,message) on public.game_wishes to authenticated;
grant update(status) on public.game_wishes to authenticated;

create policy game_wishes_read on public.game_wishes for select to authenticated
using ((select auth.uid()) = user_id or (select public.is_admin()));
create policy game_wishes_submit on public.game_wishes for insert to authenticated
with check ((select auth.uid()) = user_id and status = 'new');
create policy game_wishes_moderate on public.game_wishes for update to authenticated
using ((select public.is_admin())) with check ((select public.is_admin()));

-- Trigger runs in a private schema; it can inspect the sender's prior submissions
-- even when a request attempts concurrent inserts.
create function velden_private.check_game_wish_submission()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  submitted_at timestamptz := clock_timestamp();
  recent_count integer;
  latest_at timestamptz;
begin
  if uid is null or new.user_id is distinct from uid then
    raise exception 'Bitte zuerst anmelden.' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('game-wishes:' || uid::text, 0));
  new.sender_name := btrim(new.sender_name);
  new.title := btrim(new.title);
  new.message := btrim(new.message);
  new.created_at := submitted_at;
  if new.sender_name ~ '[[:cntrl:]]' or new.title ~ '[[:cntrl:]]'
     or (new.sender_name || ' ' || new.title || ' ' || new.message) ~* '(https?://|www\.)' then
    raise exception 'Bitte keine Links oder Steuerzeichen im Wunsch verwenden.' using errcode = '22023';
  end if;
  select count(*),max(created_at) into recent_count,latest_at from public.game_wishes
    where user_id=uid and created_at > submitted_at - interval '24 hours';
  if latest_at > submitted_at - interval '1 minute' then
    raise exception 'Bitte warte mindestens eine Minute zwischen deinen Wünschen.' using errcode = 'P0001';
  end if;
  if recent_count >= 3 then
    raise exception 'Du kannst maximal drei Game-Wünsche innerhalb von 24 Stunden senden.' using errcode = 'P0001';
  end if;
  if exists(select 1 from public.game_wishes where user_id=uid
    and created_at > submitted_at - interval '30 days'
    and lower(title)=lower(new.title) and lower(message)=lower(new.message)) then
    raise exception 'Diesen Wunsch hast du bereits gesendet.' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke all on function velden_private.check_game_wish_submission() from public, anon, authenticated;
create trigger game_wishes_submission_guard before insert on public.game_wishes
for each row execute function velden_private.check_game_wish_submission();

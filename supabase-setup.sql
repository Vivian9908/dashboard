-- Vivis Life Dashboard: Einrichtung in Supabase
-- Im Supabase-Dashboard links auf "SQL Editor", dann "New query", alles einfügen, "Run".

-- 1. Tabellen
create table if not exists public.dashboard_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.health_daily (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  steps integer,
  sleep_h numeric,
  weight_kg numeric,
  rhr integer,
  updated_at timestamptz not null default now(),
  primary key (user_id, day)
);

create table if not exists public.cal_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  time text not null default '',
  title text not null,
  source text not null default 'apple'
);
create index if not exists cal_events_user_day on public.cal_events (user_id, day);

create table if not exists public.ingest_tokens (
  user_id uuid primary key references auth.users(id) on delete cascade,
  token text not null unique
);

-- 2. Zugriff: jede Person sieht nur ihre eigenen Zeilen
alter table public.dashboard_state enable row level security;
alter table public.health_daily    enable row level security;
alter table public.cal_events      enable row level security;
alter table public.ingest_tokens   enable row level security;

drop policy if exists "eigener Stand" on public.dashboard_state;
create policy "eigener Stand" on public.dashboard_state
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "eigene Gesundheitswerte lesen" on public.health_daily;
create policy "eigene Gesundheitswerte lesen" on public.health_daily
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "eigene Termine lesen" on public.cal_events;
create policy "eigene Termine lesen" on public.cal_events
  for select to authenticated using (user_id = auth.uid());
-- ingest_tokens hat absichtlich keine Policy: nur die Funktionen unten kommen heran.

-- Zugriffsrechte für die Daten-API (nötig, falls Supabase neue Tabellen nicht automatisch freigibt)
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.dashboard_state to authenticated;
grant select on public.health_daily to authenticated;
grant select on public.cal_events to authenticated;

-- 3. updated_at serverseitig setzen
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at := now(); return new; end $$;

drop trigger if exists dashboard_state_touch on public.dashboard_state;
create trigger dashboard_state_touch before insert or update on public.dashboard_state
  for each row execute function public.touch_updated_at();

-- 4. Zugangscode für Kurzbefehle erzeugen (wird in der App aufgerufen)
create or replace function public.create_ingest_token() returns text
language plpgsql security definer set search_path = public as $$
declare t text := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.ingest_tokens (user_id, token) values (auth.uid(), t)
    on conflict (user_id) do update set token = excluded.token;
  return t;
end $$;
revoke all on function public.create_ingest_token() from public, anon;
grant execute on function public.create_ingest_token() to authenticated;

-- 5. Gesundheitswerte vom iPhone-Kurzbefehl annehmen
create or replace function public.ingest(
  p_token text, p_day date,
  p_steps integer default null, p_sleep numeric default null,
  p_weight numeric default null, p_rhr integer default null
) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid;
begin
  select user_id into uid from public.ingest_tokens where token = p_token;
  if uid is null then raise exception 'invalid token'; end if;
  if p_day < current_date - 60 or p_day > current_date + 1 then raise exception 'day out of range'; end if;
  insert into public.health_daily (user_id, day, steps, sleep_h, weight_kg, rhr)
  values (uid, p_day,
          case when p_steps  between 0 and 200000 then p_steps  end,
          case when p_sleep  between 0 and 24     then p_sleep  end,
          case when p_weight between 20 and 400   then p_weight end,
          case when p_rhr    between 20 and 250   then p_rhr    end)
  on conflict (user_id, day) do update set
    steps     = coalesce(excluded.steps,     public.health_daily.steps),
    sleep_h   = coalesce(excluded.sleep_h,   public.health_daily.sleep_h),
    weight_kg = coalesce(excluded.weight_kg, public.health_daily.weight_kg),
    rhr       = coalesce(excluded.rhr,       public.health_daily.rhr),
    updated_at = now();
end $$;

-- 6. Kalender-Termine vom iPhone-Kurzbefehl annehmen: erst Zeitraum leeren, dann Termine einzeln hinzufügen
create or replace function public.calendar_clear(p_token text, p_from date, p_to date) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid;
begin
  select user_id into uid from public.ingest_tokens where token = p_token;
  if uid is null then raise exception 'invalid token'; end if;
  delete from public.cal_events where user_id = uid and source = 'apple' and day between p_from and p_to;
end $$;

create or replace function public.calendar_add(p_token text, p_day date, p_time text, p_title text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid;
begin
  select user_id into uid from public.ingest_tokens where token = p_token;
  if uid is null then raise exception 'invalid token'; end if;
  insert into public.cal_events (user_id, day, time, title)
  values (uid, p_day, left(coalesce(p_time, ''), 5), left(p_title, 200));
end $$;

revoke all on function public.ingest(text, date, integer, numeric, numeric, integer) from public;
revoke all on function public.calendar_clear(text, date, date) from public;
revoke all on function public.calendar_add(text, date, text, text) from public;
grant execute on function public.ingest(text, date, integer, numeric, numeric, integer) to anon, authenticated;
grant execute on function public.calendar_clear(text, date, date) to anon, authenticated;
grant execute on function public.calendar_add(text, date, text, text) to anon, authenticated;

-- woistac database schema (issue #10).
-- Tables: places, reports, report_flags, profiles (the spec's "users"),
-- favorites, and ac_config for the tunable numbers of the AC status rules.
-- The user's GPS position is never stored: it is only a query argument.

create extension if not exists postgis with schema extensions;
create extension if not exists pg_trgm with schema extensions;

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------

create type public.place_category as enum (
  'cafe', 'restaurant', 'shop', 'public_place', 'free_cool_room'
);
create type public.place_source as enum ('osm', 'city', 'user');
create type public.osm_ac_tag as enum ('yes', 'no');
create type public.ac_status as enum ('confirmed', 'likely', 'no_ac', 'unknown');
create type public.ac_confidence as enum ('high', 'normal');
create type public.ac_result as enum ('on', 'off', 'none');
create type public.temp_feel as enum ('cool', 'ok', 'warm');

-- ---------------------------------------------------------------------------
-- Config: one row with every tunable number from the AC status rules doc,
-- so they can change after launch without an app update.
-- ---------------------------------------------------------------------------

create table public.ac_config (
  id boolean primary key default true check (id),
  fresh_window interval not null default interval '14 days',
  history_window interval not null default interval '90 days',
  weight_first_day numeric not null default 1.0,   -- age < 24 h
  weight_first_week numeric not null default 0.5,  -- day 2 to 7
  weight_second_week numeric not null default 0.25, -- day 8 to 14
  report_cooldown interval not null default interval '6 hours',
  flags_to_hide integer not null default 3,
  updated_at timestamptz not null default now()
);
insert into public.ac_config default values;

comment on table public.ac_config is
  'Tunable numbers for compute_ac_status() and the report rules. Exactly one row.';

-- ---------------------------------------------------------------------------
-- Places
-- ---------------------------------------------------------------------------

create table public.places (
  id uuid primary key default gen_random_uuid(),
  osm_id text unique,
  name text not null check (length(trim(name)) > 0),
  category public.place_category not null,
  location extensions.geography(point, 4326) not null,
  lat double precision generated always as
    (extensions.st_y(location::extensions.geometry)) stored,
  lng double precision generated always as
    (extensions.st_x(location::extensions.geometry)) stored,
  address text,
  opening_hours text,
  free_entry boolean not null default false,
  wheelchair text,
  osm_ac_tag public.osm_ac_tag,
  -- Set by the import's category rules (malls, cinemas, department stores,
  -- large supermarkets, chain fast food, electronics stores, museums).
  likely_ac_by_category boolean not null default false,
  -- Cached result of compute_ac_status(); never written by the app.
  ac_status public.ac_status not null default 'unknown',
  ac_confidence public.ac_confidence,
  last_confirmed_at timestamptz,
  ac_status_updated_at timestamptz,
  source public.place_source not null default 'osm',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index places_location_idx on public.places using gist (location);
create index places_category_idx on public.places (category);
create index places_ac_status_idx on public.places (ac_status);
create index places_name_trgm_idx on public.places
  using gin (name extensions.gin_trgm_ops);

-- ---------------------------------------------------------------------------
-- Profiles (one per auth user)
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text check (display_name is null or length(display_name) <= 50),
  report_count integer not null default 0,
  created_at timestamptz not null default now()
);

create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, nullif(new.raw_user_meta_data ->> 'display_name', ''));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Reports: one row per report, never edited by users.
-- ---------------------------------------------------------------------------

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references public.places (id) on delete cascade,
  user_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  ac_result public.ac_result not null,
  temp_feel public.temp_feel,
  photo_url text,
  created_at timestamptz not null default now(),
  flagged_count integer not null default 0
);

create index reports_place_created_idx
  on public.reports (place_id, created_at desc);
create index reports_user_place_created_idx
  on public.reports (user_id, place_id, created_at desc);

-- "Mark as wrong": one flag per user per report.
create table public.report_flags (
  report_id uuid not null references public.reports (id) on delete cascade,
  user_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (report_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Favorites
-- ---------------------------------------------------------------------------

create table public.favorites (
  user_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  place_id uuid not null references public.places (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, place_id)
);

-- ---------------------------------------------------------------------------
-- Report rules enforced in the database
-- ---------------------------------------------------------------------------

-- One report per user per place every 6 hours (ac_config.report_cooldown).
create function public.enforce_report_rules()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cooldown interval;
begin
  select report_cooldown into v_cooldown from public.ac_config;
  new.created_at := coalesce(new.created_at, now());
  new.flagged_count := 0;
  if exists (
    select 1 from public.reports r
    where r.user_id = new.user_id
      and r.place_id = new.place_id
      and r.created_at > new.created_at - v_cooldown
  ) then
    raise exception 'You can report this place again later.'
      using errcode = 'P0001', hint = 'report_cooldown';
  end if;
  return new;
end;
$$;

create trigger reports_enforce_rules
  before insert on public.reports
  for each row execute function public.enforce_report_rules();

create function public.bump_report_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles set report_count = report_count + 1
  where id = new.user_id;
  return new;
end;
$$;

create trigger reports_bump_count
  after insert on public.reports
  for each row execute function public.bump_report_count();

-- Keep reports.flagged_count in step with report_flags.
create function public.sync_flagged_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report uuid := coalesce(new.report_id, old.report_id);
begin
  update public.reports
  set flagged_count = (select count(*) from public.report_flags f where f.report_id = v_report)
  where id = v_report;
  return null;
end;
$$;

create trigger report_flags_sync_count
  after insert or delete on public.report_flags
  for each row execute function public.sync_flagged_count();

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.ac_config enable row level security;
alter table public.places enable row level security;
alter table public.profiles enable row level security;
alter table public.reports enable row level security;
alter table public.report_flags enable row level security;
alter table public.favorites enable row level security;

-- Config and places: readable by everyone, written only by the service role
-- (imports, compute_ac_status). Browsing works without an account.
create policy "ac_config is public" on public.ac_config
  for select to anon, authenticated using (true);

create policy "places are public" on public.places
  for select to anon, authenticated using (true);

-- Profiles: everyone can read display names; users edit only their own.
create policy "profiles are public" on public.profiles
  for select to anon, authenticated using (true);
create policy "users update own profile" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Reports: hidden once flagged by enough users, except to their author.
create policy "visible reports are public" on public.reports
  for select to anon, authenticated
  using (
    flagged_count < (select c.flags_to_hide from public.ac_config c)
    or user_id = (select auth.uid())
  );
create policy "signed-in users add own reports" on public.reports
  for insert to authenticated
  with check (user_id = (select auth.uid()));

-- Flags: a user sees and adds their own flags, never on their own report.
create policy "users see own flags" on public.report_flags
  for select to authenticated using (user_id = (select auth.uid()));
create policy "users flag others' reports" on public.report_flags
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and not exists (
      select 1 from public.reports r
      where r.id = report_id and r.user_id = (select auth.uid())
    )
  );
create policy "users remove own flags" on public.report_flags
  for delete to authenticated using (user_id = (select auth.uid()));

-- Favorites: private to each user.
create policy "users manage own favorites" on public.favorites
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Column grants: clients may only set the report fields a user chooses.
revoke insert, update, delete on public.reports from anon, authenticated;
grant insert (place_id, ac_result, temp_feel, photo_url) on public.reports to authenticated;
revoke insert, update, delete on public.places from anon, authenticated;
revoke insert, update, delete on public.ac_config from anon, authenticated;
revoke update on public.profiles from anon, authenticated;
grant update (display_name) on public.profiles to authenticated;
revoke update on public.report_flags from anon, authenticated;
revoke insert, update, delete on public.favorites from anon;
revoke update on public.favorites from authenticated;

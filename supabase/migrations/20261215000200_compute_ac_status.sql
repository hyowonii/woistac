-- compute_ac_status() (issue #11) and its recompute triggers (issue #12).
-- Implements the "woistac: AC status rules" doc in one place. The app never
-- computes status itself; it reads the cached columns on places.

-- Core rule, given a place's attributes. Split out so a BEFORE trigger on
-- places can use it with the row's new values.
create function public.ac_status_for(
  p_place_id uuid,
  p_category public.place_category,
  p_osm_ac_tag public.osm_ac_tag,
  p_likely_ac_by_category boolean,
  p_now timestamptz default now()
)
returns table (
  status public.ac_status,
  confidence public.ac_confidence,
  last_confirmed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  c public.ac_config;
  v_for numeric := 0;
  v_against numeric := 0;
  v_n_for integer := 0;
  v_n_against integer := 0;
  v_newest public.ac_result;
  v_old public.ac_result;
  v_last_on timestamptz;
  v_results public.ac_result[];
  v_times timestamptz[];
  v_age interval;
  v_w numeric;
begin
  select * into c from public.ac_config;

  -- Counted reports: not hidden by flags, one per user (their latest),
  -- and not older than the history window. Newest first.
  select
    coalesce(array_agg(l.ac_result order by l.created_at desc, l.id desc), '{}'),
    coalesce(array_agg(l.created_at order by l.created_at desc, l.id desc), '{}')
  into v_results, v_times
  from (
    select distinct on (r.user_id) r.id, r.ac_result, r.created_at
    from public.reports r
    where r.place_id = p_place_id
      and r.flagged_count < c.flags_to_hide
      and r.created_at <= p_now
    order by r.user_id, r.created_at desc, r.id desc
  ) l
  where p_now - l.created_at <= c.history_window;

  for i in 1 .. coalesce(array_length(v_results, 1), 0) loop
    v_age := p_now - v_times[i];
    if v_results[i] = 'on' and v_last_on is null then
      v_last_on := v_times[i];
    end if;

    if v_age <= c.fresh_window then
      -- 1. Recent reports (last 14 days), weighted by age.
      v_w := case
        when v_age < interval '1 day' then c.weight_first_day
        when v_age < interval '7 days' then c.weight_first_week
        else c.weight_second_week
      end;
      if v_newest is null then v_newest := v_results[i]; end if;
      if v_results[i] = 'on' then
        v_for := v_for + v_w; v_n_for := v_n_for + 1;
      else
        v_against := v_against + v_w; v_n_against := v_n_against + 1;
      end if;
    elsif v_old is null and v_results[i] in ('on', 'none') then
      -- 2. Older reports: only "on" and "none" count; the newest decides.
      v_old := v_results[i];
    end if;
  end loop;

  if v_n_for + v_n_against > 0 then
    -- On a tie, the newest report wins.
    if v_for = v_against then
      if v_newest = 'on' then v_for := v_for + 1; else v_against := v_against + 1; end if;
    end if;

    if v_for > v_against then
      return query select 'confirmed'::public.ac_status,
        case when v_n_for >= 2 and v_n_against = 0
          then 'high'::public.ac_confidence else 'normal'::public.ac_confidence end,
        v_last_on;
    else
      return query select 'no_ac'::public.ac_status,
        case when v_n_against >= 2 and v_n_for = 0
          then 'high'::public.ac_confidence else 'normal'::public.ac_confidence end,
        v_last_on;
    end if;
    return;
  end if;

  -- 2. Older reports (15 to 90 days): "on" and "none" only; an old "off"
  --    was likely temporary.
  if v_old = 'on' then
    return query select 'likely'::public.ac_status, null::public.ac_confidence, v_last_on;
    return;
  elsif v_old = 'none' then
    return query select 'no_ac'::public.ac_status, null::public.ac_confidence, v_last_on;
    return;
  end if;

  -- Free cool rooms never show "has AC" until users confirm it, so OSM tags
  -- and category rules don't apply to them.
  if p_category <> 'free_cool_room' then
    -- 3. OSM air_conditioning tag.
    if p_osm_ac_tag = 'yes' then
      return query select 'likely'::public.ac_status, null::public.ac_confidence, v_last_on;
      return;
    elsif p_osm_ac_tag = 'no' then
      return query select 'no_ac'::public.ac_status, null::public.ac_confidence, v_last_on;
      return;
    end if;

    -- 4. Category rule.
    if p_likely_ac_by_category then
      return query select 'likely'::public.ac_status, null::public.ac_confidence, v_last_on;
      return;
    end if;
  end if;

  -- 5. No usable evidence.
  return query select 'unknown'::public.ac_status, null::public.ac_confidence, v_last_on;
end;
$$;

-- The single source of truth: status, confidence and last confirmation for
-- one place, as of p_now (defaults to now; tests pass a fixed time).
create function public.compute_ac_status(
  p_place_id uuid,
  p_now timestamptz default now()
)
returns table (
  status public.ac_status,
  confidence public.ac_confidence,
  last_confirmed_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select s.*
  from public.places p,
    lateral public.ac_status_for(
      p.id, p.category, p.osm_ac_tag, p.likely_ac_by_category, p_now
    ) s
  where p.id = p_place_id;
$$;

-- Writes the computed status onto the place row.
create function public.refresh_ac_status(p_place_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.places p
  set ac_status = s.status,
      ac_confidence = s.confidence,
      last_confirmed_at = s.last_confirmed_at,
      ac_status_updated_at = now()
  from public.compute_ac_status(p_place_id) s
  where p.id = p_place_id;
end;
$$;

-- Nightly: recency weights decay even when nobody reports.
create function public.refresh_all_ac_status()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  update public.places p
  set ac_status = s.status,
      ac_confidence = s.confidence,
      last_confirmed_at = s.last_confirmed_at,
      ac_status_updated_at = now()
  from public.places q,
    lateral public.compute_ac_status(q.id) s
  where p.id = q.id
    and (p.ac_status, p.ac_confidence, p.last_confirmed_at)
      is distinct from (s.status, s.confidence, s.last_confirmed_at);
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- Triggers --------------------------------------------------------------------

create function public.reports_after_insert_refresh()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.refresh_ac_status(new.place_id);
  return null;
end;
$$;

create trigger reports_refresh_status
  after insert on public.reports
  for each row execute function public.reports_after_insert_refresh();

-- Flags: recount, then recompute the place (one trigger so the order holds).
create or replace function public.sync_flagged_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report uuid := coalesce(new.report_id, old.report_id);
  v_place uuid;
begin
  update public.reports
  set flagged_count = (select count(*) from public.report_flags f where f.report_id = v_report)
  where id = v_report
  returning place_id into v_place;
  if v_place is not null then
    perform public.refresh_ac_status(v_place);
  end if;
  return null;
end;
$$;

-- Imports that change a place's OSM tag, category or category rule get a
-- fresh status straight away.
create function public.places_before_write_status()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  s record;
begin
  if tg_op = 'UPDATE'
     and new.category is not distinct from old.category
     and new.osm_ac_tag is not distinct from old.osm_ac_tag
     and new.likely_ac_by_category is not distinct from old.likely_ac_by_category then
    new.updated_at := now();
    return new;
  end if;
  select * into s from public.ac_status_for(
    new.id, new.category, new.osm_ac_tag, new.likely_ac_by_category);
  new.ac_status := s.status;
  new.ac_confidence := s.confidence;
  new.last_confirmed_at := s.last_confirmed_at;
  new.ac_status_updated_at := now();
  new.updated_at := now();
  return new;
end;
$$;

create trigger places_status_on_write
  before insert or update on public.places
  for each row execute function public.places_before_write_status();

-- Internal functions are not part of the API.
revoke execute on function public.refresh_ac_status(uuid) from public, anon, authenticated;
revoke execute on function public.refresh_all_ac_status() from public, anon, authenticated;
revoke execute on function public.ac_status_for(uuid, public.place_category, public.osm_ac_tag, boolean, timestamptz) from public, anon, authenticated;

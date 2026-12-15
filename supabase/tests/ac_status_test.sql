-- pgTAP tests for compute_ac_status() and the report rules.
-- Run with `supabase test db`. Every row of the edge-case table in the
-- "woistac: AC status rules" doc is one test below.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(32);

-- Fixed clock for every status check.
create temporary table t_now as select timestamptz '2027-07-01 12:00:00+00' as now;

-- Users u1..u4 (profiles come from the auth trigger).
insert into auth.users (id, email)
select ('00000000-0000-0000-0000-00000000000' || n)::uuid, 'u' || n || '@example.test'
from generate_series(1, 4) n;

create function pg_temp.u(n int) returns uuid language sql as
  $$ select ('00000000-0000-0000-0000-00000000000' || n)::uuid $$;

create function pg_temp.place(
  p_name text,
  p_category place_category default 'cafe',
  p_osm osm_ac_tag default null,
  p_rule boolean default false
) returns uuid language sql as $$
  insert into places (name, category, location, osm_ac_tag, likely_ac_by_category)
  values (p_name, p_category, 'SRID=4326;POINT(13.4132 52.5219)', p_osm, p_rule)
  returning id
$$;

create function pg_temp.report(p uuid, usr int, res ac_result, age interval)
returns uuid language sql as $$
  insert into reports (place_id, user_id, ac_result, created_at)
  values (p, pg_temp.u(usr), res, (select now from t_now) - age)
  returning id
$$;

create function pg_temp.status(p uuid) returns text language sql as $$
  select s.status || coalesce(' ' || s.confidence, '')
  from compute_ac_status(p, (select now from t_now)) s
$$;

-- 1
select pg_temp.place('one on today') as id \gset
select pg_temp.report(:'id', 1, 'on', '2 hours');
select is(pg_temp.status(:'id'), 'confirmed normal', '1 "AC on" today: Confirmed, normal');

-- 2
select pg_temp.place('two on this week') as id \gset
select pg_temp.report(:'id', 1, 'on', '3 days');
select pg_temp.report(:'id', 2, 'on', '1 day');
select is(pg_temp.status(:'id'), 'confirmed high', '2 "AC on" from different users: Confirmed, high');

-- 3
select pg_temp.place('old on, new off') as id \gset
select pg_temp.report(:'id', 1, 'on', '10 days');
select pg_temp.report(:'id', 2, 'off', '1 hour');
select is(pg_temp.status(:'id'), 'no_ac normal', '"AC on" 10 days ago, "AC off" today: No AC, normal');

-- 4
select pg_temp.place('tie') as id \gset
select pg_temp.report(:'id', 1, 'on', '3 hours');
select pg_temp.report(:'id', 2, 'off', '1 hour');
select is(pg_temp.status(:'id'), 'no_ac normal', 'Tie: the newest ("off") wins');
select pg_temp.place('tie reversed') as id \gset
select pg_temp.report(:'id', 1, 'off', '3 hours');
select pg_temp.report(:'id', 2, 'on', '1 hour');
select is(pg_temp.status(:'id'), 'confirmed normal', 'Tie: the newest ("on") wins');

-- 5
select pg_temp.place('same user changes mind') as id \gset
select pg_temp.report(:'id', 1, 'on', '8 hours');
select pg_temp.report(:'id', 1, 'off', '1 hour');
select is(pg_temp.status(:'id'), 'no_ac normal', 'Same user "on" then "off" 7 h later: only "off" counts');

-- 6
select pg_temp.place('old on, osm no', 'cafe', 'no') as id \gset
select pg_temp.report(:'id', 1, 'on', '30 days');
select is(pg_temp.status(:'id'), 'likely', '"AC on" 30 days ago, OSM no: Likely');

-- 7
select pg_temp.place('old off, mall', 'shop', null, true) as id \gset
select pg_temp.report(:'id', 1, 'off', '30 days');
select is(pg_temp.status(:'id'), 'likely', '"AC off" 30 days ago, mall: Likely (old off ignored)');

-- 8
select pg_temp.place('old none, mall', 'shop', null, true) as id \gset
select pg_temp.report(:'id', 1, 'none', '40 days');
select is(pg_temp.status(:'id'), 'no_ac', '"No AC here" 40 days ago, mall: No AC');

-- 9
select pg_temp.place('osm yes', 'restaurant', 'yes') as id \gset
select is(pg_temp.status(:'id'), 'likely', 'OSM air_conditioning=yes, no reports: Likely');

-- 10
select pg_temp.place('small cafe') as id \gset
select is(pg_temp.status(:'id'), 'unknown', 'Small café, no tag, no reports: Unknown');

-- 11
select pg_temp.place('cool room', 'free_cool_room') as id \gset
select is(pg_temp.status(:'id'), 'unknown', 'Free cool room, no reports: Unknown');
select pg_temp.place('cool room tagged', 'free_cool_room', 'yes', true) as id \gset
select is(pg_temp.status(:'id'), 'unknown', 'Free cool room ignores OSM tag and category rule');

-- 12
select pg_temp.place('cool room reported', 'free_cool_room') as id \gset
select pg_temp.report(:'id', 1, 'on', '1 hour');
select is(pg_temp.status(:'id'), 'confirmed normal', 'Free cool room, 1 "AC on" today: Confirmed');

-- 13
select pg_temp.place('flagged') as id \gset
select pg_temp.report(:'id', 1, 'on', '1 hour') as rid \gset
insert into report_flags (report_id, user_id) values
  (:'rid', pg_temp.u(2)), (:'rid', pg_temp.u(3)), (:'rid', pg_temp.u(4));
select is(pg_temp.status(:'id'), 'unknown', 'Report with 3 flags is ignored');
select is((select flagged_count from reports where id = :'rid'), 3, 'flagged_count follows report_flags');

-- 14: status does not depend on opening hours
select pg_temp.place('closed now') as id \gset
update places set opening_hours = 'Mo-Fr 08:00-09:00' where id = :'id';
select pg_temp.report(:'id', 1, 'on', '1 hour');
select is(pg_temp.status(:'id'), 'confirmed normal', 'Closed place keeps its status');

-- More rules ------------------------------------------------------------------

select pg_temp.place('weights') as id \gset
select pg_temp.report(:'id', 1, 'on', '2 days');    -- 0.5
select pg_temp.report(:'id', 2, 'on', '3 days');    -- 0.5
select pg_temp.report(:'id', 3, 'off', '20 hours'); -- 1.0, tie, newest wins
select is(pg_temp.status(:'id'), 'no_ac normal', 'Weights tie at 1.0: the newest report wins');

select pg_temp.place('ancient') as id \gset
select pg_temp.report(:'id', 1, 'none', '100 days');
select is(pg_temp.status(:'id'), 'unknown', 'Reports older than 90 days are ignored');

select pg_temp.place('last confirmed') as id \gset
select pg_temp.report(:'id', 1, 'on', '2 hours');
select is(
  (select last_confirmed_at from compute_ac_status(:'id', (select now from t_now))),
  (select now - interval '2 hours' from t_now),
  'last_confirmed_at is the newest counted "AC on"'
);

-- Cached status on the place row follows new reports.
select pg_temp.place('cache') as id \gset
insert into reports (place_id, user_id, ac_result) values (:'id', pg_temp.u(1), 'on');
select is((select ac_status::text from places where id = :'id'), 'confirmed', 'Insert trigger updates places.ac_status');

-- 6-hour limit per user and place.
select throws_ok(
  format($q$insert into reports (place_id, user_id, ac_result) values (%L, %L, 'off')$q$, :'id', pg_temp.u(1)),
  'P0001', null, 'Second report within 6 hours is refused'
);
select lives_ok(
  format($q$insert into reports (place_id, user_id, ac_result) values (%L, %L, 'off')$q$, :'id', pg_temp.u(2)),
  'Another user can report the same place'
);
select is((select report_count from profiles where id = pg_temp.u(2)), 6, 'profiles.report_count counts reports');

-- Row-level security ---------------------------------------------------------

set local role anon;
select throws_ok(
  format($q$insert into reports (place_id, ac_result) values (%L, 'on')$q$, :'id'),
  '42501', null, 'Anonymous users cannot report'
);
select ok((select count(*) from places) > 0, 'Anonymous users can browse places');
reset role;

set local role authenticated;
select set_config('request.jwt.claims', json_build_object('sub', pg_temp.u(3), 'role', 'authenticated')::text, true);
select throws_ok(
  format($q$insert into reports (place_id, user_id, ac_result) values (%L, %L, 'on')$q$, :'id', pg_temp.u(4)),
  '42501', null, 'A user cannot report as someone else'
);
select is(
  (select count(*)::int from reports r join places p on p.id = r.place_id where p.name = 'flagged'),
  0, 'Hidden (flagged) reports are not shown to other users'
);
select set_config('request.jwt.claims', json_build_object('sub', pg_temp.u(1), 'role', 'authenticated')::text, true);
select is(
  (select count(*)::int from reports r join places p on p.id = r.place_id where p.name = 'flagged'),
  1, 'Its author still sees a hidden report'
);
select throws_ok(
  $q$update places set ac_status = 'confirmed'$q$,
  '42501', null, 'Users cannot write a place''s status'
);
reset role;

-- Nearby query returns the closest first, with distances.
insert into places (name, category, location) values
  ('near', 'cafe', 'SRID=4326;POINT(13.4000 52.5210)'),
  ('far', 'cafe', 'SRID=4326;POINT(13.4000 52.5300)');
select is(
  (select array_agg(name order by distance_m) from nearby_places(52.5200, 13.4000, 2000, array['cafe']::place_category[]) where name in ('near', 'far')),
  array['near', 'far'],
  'nearby_places sorts by distance'
);
select is(
  (select count(*)::int from nearby_places(52.5219, 13.4132, 500, null, null, true)
   where ac_status = 'unknown' and category <> 'free_cool_room'),
  0, 'nearby_places can hide Unknown places but keeps free cool rooms'
);

select * from finish();
rollback;

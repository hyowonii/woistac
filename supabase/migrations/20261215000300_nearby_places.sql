-- Nearby places query (issue #13). The caller's position is a query
-- argument only and is never stored.

create function public.nearby_places(
  p_lat double precision,
  p_lng double precision,
  p_radius_m double precision default 2000,
  p_categories public.place_category[] default null,
  p_statuses public.ac_status[] default null,
  p_hide_unknown boolean default false,
  p_limit integer default 300
)
returns table (
  id uuid,
  osm_id text,
  name text,
  category public.place_category,
  lat double precision,
  lng double precision,
  address text,
  opening_hours text,
  free_entry boolean,
  ac_status public.ac_status,
  ac_confidence public.ac_confidence,
  last_confirmed_at timestamptz,
  source public.place_source,
  distance_m double precision
)
language sql
stable
set search_path = ''
as $$
  with origin as (
    select extensions.st_setsrid(
      extensions.st_makepoint(p_lng, p_lat), 4326
    )::extensions.geography as g
  )
  select p.id, p.osm_id, p.name, p.category, p.lat, p.lng, p.address,
    p.opening_hours, p.free_entry, p.ac_status, p.ac_confidence,
    p.last_confirmed_at, p.source,
    extensions.st_distance(p.location, o.g) as distance_m
  from public.places p, origin o
  where extensions.st_dwithin(p.location, o.g, least(greatest(p_radius_m, 0), 20000))
    and (p_categories is null or p.category = any (p_categories))
    and (p_statuses is null or p.ac_status = any (p_statuses))
    -- The map hides Unknown places, but free cool rooms are always shown.
    and (not p_hide_unknown or p.ac_status <> 'unknown' or p.category = 'free_cool_room')
  order by p.location operator(extensions.<->) o.g
  limit least(greatest(p_limit, 1), 1000);
$$;

grant execute on function public.nearby_places(
  double precision, double precision, double precision,
  public.place_category[], public.ac_status[], boolean, integer
) to anon, authenticated;

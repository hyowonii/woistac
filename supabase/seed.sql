-- Sample places for local development only (`supabase db reset` loads it).
-- Real data comes from the OSM and cool-rooms imports (issues #14, #17).
insert into public.places
  (name, category, location, address, opening_hours, free_entry,
   osm_ac_tag, likely_ac_by_category, source)
values
  ('ALEXA Shopping Center', 'shop', 'SRID=4326;POINT(13.4152 52.5196)',
   'Grunerstraße 20, 10179 Berlin', 'Mo-Sa 10:00-20:00', true, null, true, 'osm'),
  ('CinemaxX Potsdamer Platz', 'public_place', 'SRID=4326;POINT(13.3735 52.5090)',
   null, null, false, null, true, 'osm'),
  ('Berliner Stadtbibliothek', 'public_place', 'SRID=4326;POINT(13.4020 52.5160)',
   'Breite Str. 30-36, 10178 Berlin', 'Mo-Fr 10:00-21:00; Sa 10:00-19:00', true,
   'yes', false, 'osm'),
  ('Kühler Raum Rathaus Mitte', 'free_cool_room', 'SRID=4326;POINT(13.4110 52.5228)',
   null, null, true, null, false, 'city'),
  ('Café am Hackeschen Markt', 'cafe', 'SRID=4326;POINT(13.4020 52.5226)',
   null, null, false, 'no', false, 'osm'),
  ('Burger place Alexanderplatz', 'restaurant', 'SRID=4326;POINT(13.4110 52.5215)',
   null, null, false, null, true, 'osm');

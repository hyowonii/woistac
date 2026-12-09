# AC Finder (woistac): Product Spec

Dec 9, 2026 · @Hyowon

## Summary

woistac ("Wo ist AC?") is a mobile app that shows the nearest air-conditioned places on a map during German summer heat. It combines OpenStreetMap place listings, category rules (malls and cinemas are almost always cooled) and fresh user reports such as "AC confirmed today". The MVP launches in Berlin in May 2027, before the summer heat starts, and expands city by city after that.

## Problem

Most German homes, cafés and shops have no air conditioning, and nothing tells you which ones do. During a heatwave people guess, walk in, and walk out again.

- **No data source exists.** Only about 4,800 places in Germany are tagged with AC in OpenStreetMap, around 550 of them in Berlin. That is under 5% of restaurants and cafés.
- **Maps apps don't help.** Google Maps and Apple Maps rarely show AC, and reviews mention it only by chance.
- **AC status changes.** A unit can be broken, switched off, or too weak on a 35 °C day, so old information is unreliable.

## Target users

The first users are city residents and visitors in Berlin who need a cool place for the next hour.

| Persona | Situation | What they need |
| --- | --- | --- |
| Remote worker | Flat hits 30 °C by noon | A café or co-working space with AC and Wi-Fi nearby |
| Parent with a baby | Child can't sleep in the heat | A short walk to a mall, library or shop that is cool |
| Older resident | Heat is a health risk | Free, public, cooled places such as libraries or Berlin's official "Kühle Räume" (cool rooms) |
| Tourist | Doesn't know the city | A restaurant or museum with AC near where they are |
| Contributor | Already knows cool spots | A quick way to report AC and see their reports help others |

## Goals and success metrics

The MVP succeeds if Berlin users can find a confirmed cool place within a 10-minute walk by the end of summer 2027. The targets below are starting guesses to revisit after launch.

| Goal | Metric | Target by end of Aug 2027 |
| --- | --- | --- |
| Useful coverage | Berlin places with AC status "confirmed" or "likely" | 3,000 |
| Fresh data | Confirmed reports submitted in the last 7 days, in July | 500 per week |
| Adoption | Monthly active users in Berlin | 5,000 |
| Trust | Reports marked wrong by other users | Under 10% |
| Retention | Users who return within 7 days during a heatwave | 30% |

## MVP features

The MVP has ten Must features. Everything else waits until real users ask for it.

| Feature | Description | Priority |
| --- | --- | --- |
| Map view | OSM map with color-coded pins for confirmed, likely, unknown and no AC | Must |
| Near me | Uses GPS to center the map and list the closest cooled places by walking distance | Must |
| Place search | Search bar on the map: find a place by name ("Café Einstein") or jump to an area or address ("Alexanderplatz") and see cooled places there | Must |
| AC status per place | Status, confidence, and when it was last confirmed ("confirmed 2 hours ago") | Must |
| Open in Google Maps | Button on the place detail screen that opens the place in Google Maps for directions, reviews and photos. Apple Maps as an option on iOS | Must |
| Report AC | One tap: "AC on", "AC off or broken", "No AC here". Optional temperature feel (cool, OK, warm) | Must |
| Filters | Category (café, restaurant, shop, public place), open now, free entry, confirmed only | Must |
| Add a missing place | Pin a place not in OSM with name, category and AC status | Must |
| Sign-in | Email or Apple/Google sign-in, needed to report. Browsing works without an account | Must |
| Location consent | GDPR consent screen before GPS is used; search works without GPS | Must |
| Favorites | Save places to a personal list | Should |
| Photos | Attach a photo of the AC unit or thermometer to a report | Should |
| Heatwave alert | Push notification when the forecast passes 30 °C, with nearby cool places | Could |
| Contributor badges | Simple counts and badges for reporters | Could |

## Key screens

Five screens cover the MVP. Wireframes come next, in Figma or on paper.

1. **Onboarding and consent:** what the app does, location permission request, link to the privacy policy.
2. **Map (home):** full-screen map, search bar and filter chips at the top, "near me" button, and a bottom sheet listing the closest cooled places.
3. **Place detail:** name, category, opening hours, AC status with confidence and last confirmation, recent reports, "Open in Google Maps" button.
4. **Report AC:** three large buttons (AC on, AC off, no AC), optional temperature feel and photo, submit. Takes under 10 seconds.
5. **Profile:** sign-in, my reports, favorites, settings, Impressum and privacy policy.

## AC status model

Each place shows one of four statuses, decided by the strongest recent evidence. User reports from the last 14 days beat everything else; older evidence only sets a baseline.

| Status | Pin color | When it applies |
| --- | --- | --- |
| Confirmed | Dark blue | At least one "AC on" report in the last 14 days and no newer "AC off" report |
| Likely | Light blue | No recent reports, but OSM says `air_conditioning=yes`, or the category rule says likely, or older reports say yes |
| No AC | Grey | Recent "no AC" or "AC off" reports, or OSM says `air_conditioning=no` |
| Unknown | Outline only | No evidence at all. Shown only when the "show unknown" filter is on |

**Evidence sources, strongest first**

1. **User reports** with a timestamp. Two matching reports from different users within 14 days count as high confidence.
2. **OSM tag** `air_conditioning=yes/no`, imported from the Overpass API.
3. **Category rules** for places that almost always have AC: shopping malls, cinemas, department stores, large supermarkets, chain fast-food restaurants, Apple and electronics stores, museums, and official cool rooms. Bakeries, small cafés and Spätis default to unknown.

**Handling wrong reports:** users can mark a report as wrong. A report needs a sign-in, and one user can report the same place at most once per 6 hours.

## Data model

Four tables in Postgres with PostGIS hold everything the MVP needs. The place's current status is computed from reports and cached on the place row.

| Table | Key fields | Notes |
| --- | --- | --- |
| places | id, osm\_id (nullable), name, category, location (geography point), address, opening\_hours, osm\_ac\_tag, ac\_status, ac\_confidence, last\_confirmed\_at, source (osm or user) | Spatial index on location for "near me" queries |
| reports | id, place\_id, user\_id, ac\_result (on, off, none), temp\_feel, photo\_url, created\_at, flagged\_count | One row per report, never edited |
| users | id, display\_name, created\_at, report\_count | Auth handled by the backend; no location history is stored |
| favorites | user\_id, place\_id, created\_at | Should-have feature |

The user's GPS position is used only on the device and in the search query. It is not saved on the server.

## Tech stack

Flutter for one codebase on iOS and Android, with Supabase as the backend.

| Layer | Choice | Why |
| --- | --- | --- |
| App | Flutter (Dart), Riverpod for state | One codebase for both stores, mature map and location plugins |
| Map | flutter\_map with OpenStreetMap tiles | Free and flexible. Needs a tile provider with a fair-use plan for production traffic |
| Location | geolocator package | GPS position and permission handling |
| Backend | Supabase (Postgres + PostGIS, Auth, Storage) | Radius queries in SQL, sign-in and photo storage in one service, EU hosting available |
| Search | Postgres full-text and trigram search for place names; a geocoding API (such as Photon or a hosted Nominatim plan) for areas and addresses | Name search stays in our own data. The public Nominatim server allows only about 1 request per second, too little for an app |
| Google Maps link | url\_launcher with a Google Maps URL (`google.com/maps/search/?api=1&query=…`) | Free, no API key. Opens the Google Maps app if installed |
| Place import | Overpass API script, run weekly | Pulls OSM places for the launch city and applies category rules |
| Analytics and crashes | Privacy-friendly analytics plus Sentry or Firebase Crashlytics | Needs consent under GDPR |

An iOS build needs a Mac with Xcode.

## Legal and privacy

The app collects location data and user content in Germany, so five items must be done before launch. Check them with a lawyer or tax advisor if the app will earn money.

- [ ] **Privacy policy (Datenschutzerklärung)** covering location, accounts, photos, analytics and the backend's hosting region
- [ ] **Location consent screen** shown before GPS is used, with a way to use the app without GPS
- [ ] **Impressum** with name and contact address, reachable from the app and the store listing
- [ ] **Terms of use** saying reports are user opinions and the app is not liable for wrong AC information
- [ ] **OSM attribution** "© OpenStreetMap contributors" visible on the map (ODbL license)

If the app shows ads or subscriptions, it also needs EU trader status in both stores and a Gewerbeanmeldung.

## Out of scope for the MVP

These wait until after the Berlin launch shows real demand.

- Cities other than Berlin (the data import works anywhere, but seeding and testing is Berlin only)
- Web version
- Indoor temperature sensors or partner data from businesses
- Paid listings or a business dashboard for owners
- Reviews, ratings and comments beyond AC reports
- Offline maps
- Writing confirmed AC data back to OSM (planned for later)
- Languages other than German and English

## Risks and open questions

The biggest risk is an empty map: without enough reports in the first weeks, users see mostly "likely" and "unknown" pins and leave.

| Risk | Mitigation |
| --- | --- |
| Too few reports at launch (cold start) | Seed 300+ Berlin places yourself and with friends in April and May; category rules fill the rest |
| Summer is short, so usage is seasonal | Launch in May; keep winter as build time; consider "warm places" in winter later |
| Wrong or spam reports | Sign-in to report, rate limits, "mark as wrong", 14-day expiry |
| Map tile costs grow with users | Use a tile provider with a free tier and set a usage cap |
| GDPR complaint | No stored location history, clear consent, EU hosting |

**Open questions**

- Free forever, or ads or a small subscription later? This decides the legal and tax setup.
- Can Berlin's official cool rooms ("Kühle Räume" on the city's heat-protection map) be imported as a separate category? The data does not appear to be published as open data, so this needs a request to the city.
- Do businesses get a way to claim their place and confirm AC themselves?

## Timeline

The plan targets a Berlin launch around 15 May 2027, before the first heatwaves. Dates assume part-time work and existing Flutter experience, so only a short setup phase comes first.

&#91;embedded content: MVP timeline · 8 phases, launch mid-May 2027\]

If a phase slips, cut Should features before moving the launch: a late-June launch misses much of the season.

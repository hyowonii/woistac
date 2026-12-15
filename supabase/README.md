# Supabase backend

Postgres schema, rules and tests for woistac. Everything here is applied
with the [Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started).

| File | What it does |
| --- | --- |
| `migrations/…_schema.sql` | Tables `places`, `reports`, `report_flags`, `profiles`, `favorites`, `ac_config`; PostGIS location with a spatial index; row-level security; the 6-hour report limit |
| `migrations/…_compute_ac_status.sql` | `compute_ac_status(place_id)`, the one place the AC status rules live, and triggers that refresh `places.ac_status` on every report and flag |
| `migrations/…_nearby_places.sql` | `nearby_places(lat, lng, radius, …)` RPC for the map |
| `migrations/…_nightly_ac_status.sql` | pg_cron job that recomputes every place at 02:15 UTC, because report weights decay |
| `tests/ac_status_test.sql` | pgTAP tests: every edge case from the AC status rules doc, plus the report rules and RLS |
| `seed.sql` | Six sample Berlin places for local development |

Tunable numbers (14 days, 90 days, weights, 6 hours, 3 flags) live in the
one-row `ac_config` table. Change them with SQL; no app update needed.

## Rules in short

- Anyone can read places, visible reports and display names. Signed-in
  users can add their own reports, flag other people's reports, edit their
  display name and manage their favorites. Nobody but the service role
  writes places or statuses.
- One report per user per place every 6 hours (`report_cooldown`).
- A report with 3 flags (`flags_to_hide`) is hidden from others and stops
  counting. Its author still sees it.
- The user's GPS position is never stored. The app currently loads places
  around Berlin's center, so the position is not even sent.

## Local development

```bash
supabase start          # needs Docker; prints the local URL and anon key
supabase db reset       # applies migrations and seed.sql
supabase test db        # runs the pgTAP tests
```

Run the app against it with a `supabase.env.json` in the repo root (copy
`supabase.env.example.json`; it is git-ignored):

```bash
flutter run --dart-define-from-file=supabase.env.json
```

Without that file the app uses the built-in sample places. On the Android
emulator, use `http://10.0.2.2:54321` as the local URL.

## Hosted project (issue #5)

1. Create a project at supabase.com in an EU region (Frankfurt).
2. `supabase link --project-ref <your-project-ref>`
3. `supabase db push` to apply the migrations. pg_cron and PostGIS are
   created by the migrations.
4. Put the project URL and anon (publishable) key from Project Settings → API
   into `supabase.env.json`.

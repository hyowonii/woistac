# woistac

"Wo ist AC?" A Flutter app (Android and iOS) that shows the nearest
air-conditioned places on a map during German summer heat. MVP launches in
Berlin.

## Stack

- Flutter, Riverpod 3 for state, go_router for navigation
- flutter_map with OpenStreetMap tiles (attribution shown on the map)
- geolocator for GPS, behind a GDPR consent screen
- Supabase backend (Postgres + PostGIS), see [supabase/README.md](supabase/README.md).
  Without Supabase keys the app falls back to `FakePlacesRepository`

## Project layout

```
lib/
  main.dart, app.dart
  core/         constants, theme, router, shared preferences
  features/
    onboarding/   consent screen (shown once)
    location/     geolocator wrapper, consent and position providers
    places/       Place and report models, repository, providers
    map/          home map, filters, markers, nearby sheet
    place_detail/ place info, recent reports, Open in Google Maps
    report/       report AC (on, off, none) + temperature feel
    profile/      sign-in, settings, Impressum, privacy
supabase/       database migrations, pgTAP tests, local seed data
test/           unit tests for the AC status rule, distance sort, row mapping
tool/           setup_platforms.sh
```

## First run

1. Install Flutter 3.44 or newer: <https://docs.flutter.dev/get-started/install/macos>
   (or `brew install --cask flutter`), then run `flutter doctor`.
2. For iOS: install Xcode from the App Store, then
   `sudo xcode-select -s /Applications/Xcode.app` and `sudo gem install cocoapods`
   (or `brew install cocoapods`).
3. For Android: install Android Studio, open its SDK Manager once, then
   `flutter doctor --android-licenses`.
4. Generate the platform folders and permission entries:

   ```bash
   ./tool/setup_platforms.sh
   ```

5. Check and run:

   ```bash
   flutter analyze
   flutter test
   flutter run
   ```

   To use the Supabase backend, see [supabase/README.md](supabase/README.md)
   and run `flutter run --dart-define-from-file=supabase.env.json`.

## Notes

- `tile.openstreetmap.org` is fine for development only. Switch
  `AppConstants.tileUrlTemplate` to a provider with a fair-use plan before
  launch.
- The user's position stays on the device and is never sent to a server.

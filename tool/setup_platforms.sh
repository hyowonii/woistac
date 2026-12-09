#!/usr/bin/env bash
# Generates the android/ and ios/ folders with `flutter create`, then adds
# the location permission entries geolocator needs. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")/.."

flutter create . --platforms=android,ios --org de.woistac --project-name woistac

# flutter create adds a counter-app test that does not match this app.
if grep -q "MyApp" test/widget_test.dart 2>/dev/null; then
  rm test/widget_test.dart
fi

# iOS: permission text shown in the system location prompt.
PLIST=ios/Runner/Info.plist
if ! /usr/libexec/PlistBuddy -c "Print :NSLocationWhenInUseUsageDescription" "$PLIST" >/dev/null 2>&1; then
  /usr/libexec/PlistBuddy -c "Add :NSLocationWhenInUseUsageDescription string 'woistac uses your location on this phone to show cool places near you. It is never saved on our servers.'" "$PLIST"
fi

# Android: location permissions (foreground only).
MANIFEST=android/app/src/main/AndroidManifest.xml
if ! grep -q "ACCESS_FINE_LOCATION" "$MANIFEST"; then
  perl -0pi -e 's|(<manifest[^>]*>)|$1\n    <uses-permission android:name="android.permission.INTERNET" />\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />|' "$MANIFEST"
fi

# Lets url_launcher open Google Maps and the browser on Android 11+.
if ! grep -q "<queries>" "$MANIFEST"; then
  perl -0pi -e 's|(\s*<application)|\n    <queries>\n        <intent>\n            <action android:name="android.intent.action.VIEW" />\n            <data android:scheme="https" />\n        </intent>\n    </queries>$1|' "$MANIFEST"
fi

flutter pub get
echo "Done. Run: flutter run"

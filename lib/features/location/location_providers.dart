import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/preferences.dart';
import 'location_service.dart';

final locationServiceProvider =
    Provider<LocationService>((ref) => const LocationService());

const _consentKey = 'location_consent';

/// The GDPR consent answer from onboarding: null until answered, then
/// true (GPS allowed) or false (search only). Stored on the device only.
final locationConsentProvider =
    NotifierProvider<LocationConsentNotifier, bool?>(
  LocationConsentNotifier.new,
);

class LocationConsentNotifier extends Notifier<bool?> {
  @override
  bool? build() => ref.watch(sharedPreferencesProvider).getBool(_consentKey);

  Future<void> answer({required bool allowed}) async {
    await ref.read(sharedPreferencesProvider).setBool(_consentKey, allowed);
    state = allowed;
  }
}

/// The user's position, or null when not yet located or consent was not
/// given. The position stays on the device; it is never sent or stored.
final currentPositionProvider =
    AsyncNotifierProvider<CurrentPositionNotifier, LatLng?>(
  CurrentPositionNotifier.new,
  // No automatic retry: each attempt can open a system location dialog,
  // so a failure stays shown until the user taps "near me" again.
  retry: _noRetry,
);

Duration? _noRetry(int retryCount, Object error) => null;

class CurrentPositionNotifier extends AsyncNotifier<LatLng?> {
  @override
  Future<LatLng?> build() async {
    final consent = ref.watch(locationConsentProvider);
    if (consent != true) return null;
    return ref.read(locationServiceProvider).currentPosition();
  }

  /// Called from the "near me" button, after the UI has asked for consent.
  /// Re-runs the permission flow and reads a fresh position.
  Future<void> locate() async {
    if (ref.read(locationConsentProvider) != true) {
      // Changing consent rebuilds this provider, which locates.
      await ref.read(locationConsentProvider.notifier).answer(allowed: true);
    } else {
      ref.invalidateSelf();
    }
    try {
      await future;
    } on Object {
      // The error is kept in state for the UI to show.
    }
  }
}

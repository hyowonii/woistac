import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants.dart';
import '../../core/supabase_config.dart';
import '../location/location_providers.dart';
import 'data/places_repository.dart';
import 'data/supabase_places_repository.dart';
import 'domain/place.dart';
import 'domain/report.dart';

/// The Supabase backend when its URL and key were passed at build time,
/// otherwise the built-in sample places.
final placesRepositoryProvider = Provider<PlacesRepository>(
  (ref) => SupabaseConfig.isConfigured
      ? SupabasePlacesRepository(Supabase.instance.client)
      : FakePlacesRepository(),
);

final placesProvider = FutureProvider<List<Place>>(
  (ref) => ref.watch(placesRepositoryProvider).fetchPlaces(),
);

final placeProvider = FutureProvider.family<Place?, String>((ref, id) async {
  final places = await ref.watch(placesProvider.future);
  for (final p in places) {
    if (p.id == id) return p;
  }
  return null;
});

final placeReportsProvider = FutureProvider.family<List<AcReport>, String>(
  (ref, id) => ref.watch(placesRepositoryProvider).reportsFor(id),
);

/// A place with its straight-line distance from the reference point.
typedef NearbyPlace = ({Place place, double meters});

/// Cooled places (confirmed or likely) sorted by distance from the user,
/// or from the city center when GPS is off.
final nearbyPlacesProvider = FutureProvider<List<NearbyPlace>>((ref) async {
  final places = await ref.watch(placesProvider.future);
  final position = ref.watch(currentPositionProvider).value;
  final origin = position ?? AppConstants.berlinCenter;
  return sortByDistance(
    places.where(
      (p) => p.acStatus == AcStatus.confirmed || p.acStatus == AcStatus.likely,
    ),
    origin,
  );
});

const _distance = Distance();

List<NearbyPlace> sortByDistance(Iterable<Place> places, LatLng origin) {
  return [
    for (final p in places)
      (
        place: p,
        meters: _distance(origin, p.location),
      ),
  ]..sort((a, b) => a.meters.compareTo(b.meters));
}

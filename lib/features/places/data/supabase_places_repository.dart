import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants.dart';
import '../domain/place.dart';
import '../domain/report.dart';
import 'places_repository.dart';

/// Thrown when a report is sent without a signed-in user.
class SignInRequiredException implements Exception {
  const SignInRequiredException();
  @override
  String toString() => 'Sign in to report AC.';
}

/// Thrown when the user already reported this place in the last 6 hours.
class ReportTooSoonException implements Exception {
  const ReportTooSoonException();
  @override
  String toString() => 'You reported this place recently. Try again later.';
}

/// Places and reports from the Supabase backend (see `supabase/`).
///
/// Places are loaded around the city center, not the user's position, so
/// the position never leaves the phone. The status comes from the
/// database's compute_ac_status(); the app does not compute it.
class SupabasePlacesRepository implements PlacesRepository {
  SupabasePlacesRepository(this._client);

  final SupabaseClient _client;

  static const double _radiusMeters = 15000;
  static const int _maxPlaces = 1000;

  @override
  Future<List<Place>> fetchPlaces() async {
    final rows = await _client.rpc<List<dynamic>>(
      'nearby_places',
      params: {
        'p_lat': AppConstants.berlinCenter.latitude,
        'p_lng': AppConstants.berlinCenter.longitude,
        'p_radius_m': _radiusMeters,
        'p_hide_unknown': true,
        'p_limit': _maxPlaces,
      },
    );
    return [for (final row in rows) placeFromRow(row as Map<String, dynamic>)];
  }

  @override
  Future<void> submitReport(AcReport report) async {
    if (_client.auth.currentUser == null) throw const SignInRequiredException();
    try {
      await _client.from('reports').insert({
        'place_id': report.placeId,
        'ac_result': report.result.name,
        'temp_feel': report.tempFeel?.name,
      });
    } on PostgrestException catch (e) {
      if (e.hint == 'report_cooldown') throw const ReportTooSoonException();
      rethrow;
    }
  }

  @override
  Future<List<AcReport>> reportsFor(String placeId) async {
    final rows = await _client
        .from('reports')
        .select('place_id, ac_result, temp_feel, created_at')
        .eq('place_id', placeId)
        .order('created_at', ascending: false)
        .limit(20);
    return [for (final row in rows) reportFromRow(row)];
  }
}

/// Maps a row of the `nearby_places` RPC to a [Place].
Place placeFromRow(Map<String, dynamic> row) => Place(
  id: row['id'] as String,
  osmId: row['osm_id'] as String?,
  name: row['name'] as String,
  category: _category(row['category'] as String),
  location: LatLng(
    (row['lat'] as num).toDouble(),
    (row['lng'] as num).toDouble(),
  ),
  address: row['address'] as String?,
  openingHours: row['opening_hours'] as String?,
  freeEntry: row['free_entry'] as bool? ?? false,
  acStatus: _status(row['ac_status'] as String),
  acConfidence: switch (row['ac_confidence']) {
    'high' => AcConfidence.high,
    'normal' => AcConfidence.normal,
    _ => null,
  },
  lastConfirmedAt: _time(row['last_confirmed_at']),
  source: switch (row['source']) {
    'city' => PlaceSource.city,
    'user' => PlaceSource.user,
    _ => PlaceSource.osm,
  },
);

/// Maps a row of the `reports` table to an [AcReport].
AcReport reportFromRow(Map<String, dynamic> row) => AcReport(
  placeId: row['place_id'] as String,
  result: AcResult.values.byName(row['ac_result'] as String),
  tempFeel: switch (row['temp_feel']) {
    final String feel => TempFeel.values.byName(feel),
    _ => null,
  },
  createdAt: _time(row['created_at'])!,
);

PlaceCategory _category(String value) => switch (value) {
  'cafe' => PlaceCategory.cafe,
  'restaurant' => PlaceCategory.restaurant,
  'shop' => PlaceCategory.shop,
  'free_cool_room' => PlaceCategory.freeCoolRoom,
  _ => PlaceCategory.publicPlace,
};

AcStatus _status(String value) => switch (value) {
  'confirmed' => AcStatus.confirmed,
  'likely' => AcStatus.likely,
  'no_ac' => AcStatus.noAc,
  _ => AcStatus.unknown,
};

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value).toLocal() : null;

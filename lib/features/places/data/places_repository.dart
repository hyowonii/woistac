import 'package:latlong2/latlong.dart';

import '../domain/place.dart';
import '../domain/report.dart';

/// Where places and reports come from. The MVP backend is Supabase; this
/// interface lets the screens be built against sample data first.
abstract interface class PlacesRepository {
  Future<List<Place>> fetchPlaces();
  Future<void> submitReport(AcReport report);
  Future<List<AcReport>> reportsFor(String placeId);
}

/// In-memory sample data around Berlin Mitte. Replace with a
/// SupabasePlacesRepository once the backend exists.
class FakePlacesRepository implements PlacesRepository {
  FakePlacesRepository({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final List<AcReport> _reports = [];

  late final List<Place> _places = [
    Place(
      id: 'alexa',
      name: 'ALEXA Shopping Center',
      category: PlaceCategory.shop,
      location: const LatLng(52.5196, 13.4152),
      address: 'Grunerstraße 20, 10179 Berlin',
      openingHours: 'Mo-Sa 10:00-20:00',
      acStatus: AcStatus.confirmed,
      lastConfirmedAt: _clock().subtract(const Duration(hours: 2)),
    ),
    const Place(
      id: 'cinemaxx',
      name: 'CinemaxX Potsdamer Platz',
      category: PlaceCategory.publicPlace,
      location: LatLng(52.5090, 13.3735),
      acStatus: AcStatus.likely,
    ),
    const Place(
      id: 'zlb',
      name: 'Berliner Stadtbibliothek',
      category: PlaceCategory.publicPlace,
      location: LatLng(52.5160, 13.4020),
      address: 'Breite Str. 30-36, 10178 Berlin',
      openingHours: 'Mo-Fr 10:00-21:00; Sa 10:00-19:00',
      acStatus: AcStatus.likely,
    ),
    const Place(
      id: 'cool-room-1',
      name: 'Kühler Raum Rathaus Mitte',
      category: PlaceCategory.freeCoolRoom,
      location: LatLng(52.5228, 13.4110),
      acStatus: AcStatus.unknown,
      source: PlaceSource.city,
    ),
    const Place(
      id: 'cafe-1',
      name: 'Café am Hackeschen Markt',
      category: PlaceCategory.cafe,
      location: LatLng(52.5226, 13.4020),
      acStatus: AcStatus.noAc,
    ),
    const Place(
      id: 'restaurant-1',
      name: 'Burger place Alexanderplatz',
      category: PlaceCategory.restaurant,
      location: LatLng(52.5215, 13.4110),
      acStatus: AcStatus.likely,
    ),
  ];

  @override
  Future<List<Place>> fetchPlaces() async {
    return [
      for (final p in _places)
        p.copyWith(
          acStatus: statusFromReports(
            _reports.where((r) => r.placeId == p.id).toList(),
            baseline: p.acStatus,
            now: _clock(),
          ),
          lastConfirmedAt: _lastOn(p.id),
        ),
    ];
  }

  DateTime? _lastOn(String placeId) {
    final ons = _reports
        .where((r) => r.placeId == placeId && r.result == AcResult.on)
        .map((r) => r.createdAt);
    if (ons.isEmpty) return null;
    return ons.reduce((a, b) => a.isAfter(b) ? a : b);
  }

  @override
  Future<void> submitReport(AcReport report) async => _reports.add(report);

  @override
  Future<List<AcReport>> reportsFor(String placeId) async =>
      _reports.where((r) => r.placeId == placeId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

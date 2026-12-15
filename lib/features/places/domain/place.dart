import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';

/// The four statuses from the spec's AC status model.
enum AcStatus {
  confirmed('Confirmed', Color(0xFF0D47A1)),
  likely('Likely', Color(0xFF64B5F6)),
  noAc('No AC', Color(0xFF9E9E9E)),
  unknown('Unknown', Color(0xFF616161));

  const AcStatus(this.label, this.color);
  final String label;
  final Color color;
}

/// How sure the status is. Only Confirmed and No AC from recent reports
/// carry one.
enum AcConfidence { high, normal }

enum PlaceCategory {
  cafe('Café', Icons.local_cafe),
  restaurant('Restaurant', Icons.restaurant),
  shop('Shop', Icons.storefront),
  publicPlace('Public place', Icons.account_balance),
  freeCoolRoom('Free cool room', Icons.ac_unit);

  const PlaceCategory(this.label, this.icon);
  final String label;
  final IconData icon;
}

enum PlaceSource { osm, city, user }

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.acStatus,
    this.acConfidence,
    this.freeEntry = false,
    this.address,
    this.openingHours,
    this.lastConfirmedAt,
    this.osmId,
    this.source = PlaceSource.osm,
  });

  final String id;
  final String? osmId;
  final String name;
  final PlaceCategory category;
  final LatLng location;
  final String? address;
  final String? openingHours;
  final AcStatus acStatus;
  final AcConfidence? acConfidence;
  final bool freeEntry;
  final DateTime? lastConfirmedAt;
  final PlaceSource source;

  Place copyWith({AcStatus? acStatus, DateTime? lastConfirmedAt}) => Place(
      id: id,
      osmId: osmId,
      name: name,
      category: category,
      location: location,
      address: address,
      openingHours: openingHours,
      acStatus: acStatus ?? this.acStatus,
      acConfidence: acConfidence,
      freeEntry: freeEntry,
      lastConfirmedAt: lastConfirmedAt ?? this.lastConfirmedAt,
      source: source,
      );
}

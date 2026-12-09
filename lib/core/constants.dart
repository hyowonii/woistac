import 'package:latlong2/latlong.dart';

/// App-wide constants.
abstract final class AppConstants {
  /// Berlin, Alexanderplatz. Used when GPS is off or not allowed.
  static const LatLng berlinCenter = LatLng(52.5219, 13.4132);
  static const double defaultZoom = 14;
  static const double nearMeZoom = 16;

  /// OSM's public tile server is for light use only. Swap for a tile
  /// provider with a fair-use plan before production (see the spec).
  static const String tileUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Sent as the User-Agent to the tile server, as OSM's tile policy asks.
  static const String userAgentPackageName = 'de.woistac.app';

  static const String osmCopyrightUrl =
      'https://www.openstreetmap.org/copyright';

  /// Reports older than this no longer make a place "confirmed".
  static const Duration reportFreshness = Duration(days: 14);
}

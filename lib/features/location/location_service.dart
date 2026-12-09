import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum LocationFailure {
  /// GPS is switched off on the device.
  serviceDisabled,

  /// The user said no this time; we may ask again later.
  denied,

  /// The user said "never"; only the system settings can change it.
  deniedForever,
}

class LocationException implements Exception {
  const LocationException(this.failure);
  final LocationFailure failure;

  String get message => switch (failure) {
        LocationFailure.serviceDisabled =>
          'Location is turned off. Turn it on to see places near you.',
        LocationFailure.denied =>
          'Location permission was not given. You can still search the map.',
        LocationFailure.deniedForever =>
          'Location is blocked for woistac. Allow it in Settings to use "near me".',
      };
}

/// Thin wrapper over geolocator so the permission flow lives in one place
/// and can be faked in tests.
class LocationService {
  const LocationService();

  /// Asks for permission if needed, then returns the current position.
  /// Throws [LocationException] when the position cannot be read.
  Future<LatLng> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationFailure.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied:
        throw const LocationException(LocationFailure.denied);
      case LocationPermission.deniedForever:
        throw const LocationException(LocationFailure.deniedForever);
      case LocationPermission.whileInUse:
      case LocationPermission.always:
      case LocationPermission.unableToDetermine:
        break;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(position.latitude, position.longitude);
  }

  Future<bool> openSettingsFor(LocationFailure failure) =>
      failure == LocationFailure.serviceDisabled
          ? Geolocator.openLocationSettings()
          : Geolocator.openAppSettings();
}

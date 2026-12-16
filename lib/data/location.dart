import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../l10n/l10n.dart';

class LocationUnavailable implements Exception {
  const LocationUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

Future<LatLng> Function() locateUser = _deviceLocation;

Future<LatLng> _deviceLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw LocationUnavailable(currentL10n.locationServiceDisabled);
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  switch (permission) {
    case LocationPermission.denied:
      throw LocationUnavailable(currentL10n.locationPermissionDenied);
    case LocationPermission.deniedForever:
      throw LocationUnavailable(currentL10n.locationPermissionForever);
    case LocationPermission.whileInUse ||
        LocationPermission.always ||
        LocationPermission.unableToDetermine:
      break;
  }
  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(position.latitude, position.longitude);
  } catch (_) {
    throw LocationUnavailable(currentL10n.locationUnavailable);
  }
}

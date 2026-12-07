import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

typedef DeviceLocationReader = Future<LatLng?> Function({
  required bool allowed,
  bool requestPermission,
});

Future<LatLng?> foregroundLocation({
  required bool allowed,
  bool requestPermission = false,
}) async {
  if (!allowed) return null;
  try {
    // On the web, getCurrentPosition itself prompts for permission.
    // Requesting permission separately would make an untimed position request.
    if (!kIsWeb || !requestPermission) {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
    }
    const timeLimit = Duration(seconds: 15);
    final point = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: timeLimit,
      ),
    ).timeout(timeLimit);
    return LatLng(point.latitude, point.longitude);
  } on Exception {
    return null;
  } on UnsupportedError {
    return null;
  }
}

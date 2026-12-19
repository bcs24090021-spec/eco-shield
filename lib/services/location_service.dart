import 'package:geolocator/geolocator.dart';

import '../models/waste.dart';

class LocationService {
  static Uri directionsTo(RecyclingPoint point) {
    final placeId = point.googlePlaceId;
    // Leave the origin unset so Maps follows the device's live location.
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': placeId == null
          ? '${point.latitude},${point.longitude}'
          : '${point.name}, ${point.address}',
      'destination_place_id': ?placeId,
      'travelmode': 'driving',
      'dir_action': 'navigate',
    });
  }

  Future<Position> currentPosition() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const PermissionDeniedException(
        'Location permission was not granted.',
      );
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationServiceDisabledException();
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }
}

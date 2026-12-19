import 'package:ecoshield/data/app_data.dart';
import 'package:ecoshield/models/waste.dart';
import 'package:ecoshield/services/location_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final point in defaultRecyclingPoints) {
    test('navigate from the live device location to ${point.name}', () {
      final uri = LocationService.directionsTo(point);
      expect(uri.origin, 'https://www.google.com');
      expect(uri.path, '/maps/dir/');
      expect(uri.queryParameters, {
        'api': '1',
        'destination': '${point.name}, ${point.address}',
        'destination_place_id': point.googlePlaceId,
        'travelmode': 'driving',
        'dir_action': 'navigate',
      });
    });
  }

  test(
    'a centre without a place ID uses coordinates only for its destination',
    () {
      const point = RecyclingPoint('Centre', 'Sibu', [], 2.3, 111.8, '');
      final params = LocationService.directionsTo(point).queryParameters;
      expect(params['destination'], '2.3,111.8');
      expect(params.containsKey('destination_place_id'), isFalse);
      expect(params.containsKey('origin'), isFalse);
    },
  );
}

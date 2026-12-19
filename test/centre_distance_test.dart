import 'package:ecoshield/data/app_data.dart';
import 'package:ecoshield/models/centre_distance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

Position _fix(double latitude, double longitude) => Position(
  latitude: latitude,
  longitude: longitude,
  timestamp: DateTime.utc(2026),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  test('no fix leaves the directory in order without distance labels', () {
    final centres = CentreDistance.fromPosition(defaultRecyclingPoints, null);
    expect(centres.map((c) => c.point), defaultRecyclingPoints);
    expect(centres.map((c) => c.label), everyElement(isNull));
    expect(centres.first.isFarAway, isFalse);
  });

  test('Sibu fix distinguishes nearby centres and preserves map targets', () {
    final centres = CentreDistance.fromPosition(
      defaultRecyclingPoints,
      _fix(2.308, 111.844),
    );
    expect(centres.map((c) => c.label), ['630 m', '790 m', '810 m']);
    expect(centres.map((c) => c.point), defaultRecyclingPoints);
    expect(centres.first.isFarAway, isFalse);
  });

  test('the emulator default reproduces the distant GPS reading', () {
    final centres = CentreDistance.fromPosition(
      defaultRecyclingPoints,
      _fix(37.421998, -122.084),
    );
    expect(centres.first.point.address, contains('Pahlawan'));
    expect(centres.first.metres, closeTo(12943973, 2));
    expect(centres.first.isFarAway, isTrue);
  });

  test('a fix at Pahlawan sorts it first and uses km for Rejang Park', () {
    final centres = CentreDistance.fromPosition(
      defaultRecyclingPoints,
      _fix(2.3049929, 111.8506601),
    );
    expect(centres.map((c) => c.label), ['<10 m', '1.4 km', '1.6 km']);
  });
}

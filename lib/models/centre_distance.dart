import 'package:geolocator/geolocator.dart';

import 'waste.dart';

class CentreDistance {
  const CentreDistance(this.point, this.metres);

  final RecyclingPoint point;
  final double? metres;

  static List<CentreDistance> fromPosition(
    List<RecyclingPoint> points,
    Position? position,
  ) {
    if (position == null) {
      return [for (final point in points) CentreDistance(point, null)];
    }
    return [
      for (final point in points)
        CentreDistance(
          point,
          Geolocator.distanceBetween(
            position.latitude,
            position.longitude,
            point.latitude,
            point.longitude,
          ),
        ),
    ]..sort((a, b) => a.metres!.compareTo(b.metres!));
  }

  bool get isFarAway => (metres ?? 0) >= 100000;

  String? get label {
    final value = metres;
    if (value == null) return null;
    if (value < 10) return '<10 m';
    if (value < 995) return '${(value / 10).round() * 10} m';
    return '${(value / 1000).toStringAsFixed(isFarAway ? 0 : 1)} km';
  }
}

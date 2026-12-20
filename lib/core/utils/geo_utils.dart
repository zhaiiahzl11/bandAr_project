import 'dart:math' as math;

import '../../models/studio_model.dart';

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

/// City centroids used when a studio has no saved coordinates yet.
abstract final class GeoUtils {
  static const Map<String, GeoPoint> cityCentroids = <String, GeoPoint>{
    'manila': GeoPoint(14.5995, 120.9842),
    'quezon city': GeoPoint(14.6760, 121.0437),
    'makati': GeoPoint(14.5547, 121.0244),
    'pasig': GeoPoint(14.5764, 121.0851),
    'taguig': GeoPoint(14.5176, 121.0509),
    'pasay': GeoPoint(14.5378, 120.9896),
    'mandaluyong': GeoPoint(14.5794, 121.0359),
    'caloocan': GeoPoint(14.6570, 120.9840),
    'paranaque': GeoPoint(14.4793, 121.0198),
    'las pinas': GeoPoint(14.4445, 120.9939),
    'muntinlupa': GeoPoint(14.4081, 121.0415),
    'marikina': GeoPoint(14.6507, 121.1029),
    'valenzuela': GeoPoint(14.7011, 120.9830),
    'cebu': GeoPoint(10.3157, 123.8854),
    'cebu city': GeoPoint(10.3157, 123.8854),
    'davao': GeoPoint(7.1907, 125.4553),
    'davao city': GeoPoint(7.1907, 125.4553),
    'baguio': GeoPoint(16.4023, 120.5960),
    'iloilo': GeoPoint(10.7202, 122.5621),
    'bacolod': GeoPoint(10.6765, 122.9509),
    'cagayan de oro': GeoPoint(8.4542, 124.6319),
  };

  static GeoPoint? studioPoint(StudioModel studio) {
    if (studio.hasCoordinates) {
      return GeoPoint(studio.latitude!, studio.longitude!);
    }
    return cityCentroids[studio.city.trim().toLowerCase()];
  }

  static double? distanceKm(GeoPoint a, GeoPoint b) {
    const double earthKm = 6371;
    final double dLat = _rad(b.latitude - a.latitude);
    final double dLng = _rad(b.longitude - a.longitude);
    final double lat1 = _rad(a.latitude);
    final double lat2 = _rad(b.latitude);
    final double h =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * earthKm * math.asin(math.sqrt(h));
  }

  static double _rad(double degrees) => degrees * math.pi / 180;
}

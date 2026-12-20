import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/geo_utils.dart';
import 'package:bandar_project/models/studio_model.dart';
import 'package:flutter_test/flutter_test.dart';

StudioModel _studio({
  String city = 'Manila',
  double? latitude,
  double? longitude,
}) {
  return StudioModel(
    id: 's1',
    ownerId: 'o1',
    name: 'Studio',
    address: 'Addr',
    city: city,
    contactNumber: '0900',
    houseRules: '',
    cancellationPolicy: '',
    status: StudioStatus.approved,
    latitude: latitude,
    longitude: longitude,
  );
}

void main() {
  test('missing booking mode defaults to instant', () {
    expect(_studio().bookingMode, BookingMode.instant);
    expect(_studio().isRequestToBook, isFalse);
  });

  test('studios without coordinates fall back to city centroids', () {
    final GeoPoint? point = GeoUtils.studioPoint(_studio(city: 'Makati'));
    expect(point, isNotNull);
    expect(point!.latitude, closeTo(14.5547, 0.001));
  });

  test('saved coordinates win over city fallback', () {
    final GeoPoint? point = GeoUtils.studioPoint(
      _studio(latitude: 10.3, longitude: 123.9),
    );
    expect(point!.latitude, 10.3);
    expect(point.longitude, 123.9);
  });

  test('distance between Manila and Makati is a short city hop', () {
    final double? km = GeoUtils.distanceKm(
      const GeoPoint(14.5995, 120.9842),
      const GeoPoint(14.5547, 121.0244),
    );
    expect(km, isNotNull);
    expect(km!, greaterThan(4));
    expect(km, lessThan(12));
  });
}

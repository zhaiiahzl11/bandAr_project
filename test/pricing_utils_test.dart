import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/pricing_utils.dart';
import 'package:bandar_project/models/room_model.dart';
import 'package:bandar_project/models/studio_model.dart';
import 'package:flutter_test/flutter_test.dart';

StudioModel _studio({double peakMultiplier = 1, double offPeakMultiplier = 1}) {
  return StudioModel(
    id: 's1',
    ownerId: 'o1',
    name: 'Studio',
    address: 'Addr',
    city: 'Manila',
    contactNumber: '0900',
    houseRules: 'Rules',
    cancellationPolicy: 'Policy',
    status: StudioStatus.approved,
    peakMultiplier: peakMultiplier,
    offPeakMultiplier: offPeakMultiplier,
  );
}

const RoomModel _room = RoomModel(
  id: 'r1',
  studioId: 's1',
  name: 'Room A',
  capacity: 4,
  hourlyRate: 500,
);

void main() {
  test('default multipliers keep hourly pricing', () {
    final double charge = PricingUtils.roomCharge(
      studio: _studio(),
      room: _room,
      startAt: DateTime.utc(2026, 12, 10, 10),
      hours: 2,
    );
    expect(charge, 1000);
  });

  test('peak hours apply the peak multiplier', () {
    final double charge = PricingUtils.roomCharge(
      studio: _studio(peakMultiplier: 1.5),
      room: _room,
      startAt: DateTime.utc(2026, 12, 10, 10),
      hours: 2,
    );
    expect(charge, 1500);
  });

  test('matching block hours use the block rate', () {
    const RoomModel room = RoomModel(
      id: 'r1',
      studioId: 's1',
      name: 'Room A',
      capacity: 4,
      hourlyRate: 500,
      blockHours: 3,
      blockRate: 1200,
    );
    expect(
      PricingUtils.roomCharge(
        studio: _studio(peakMultiplier: 2),
        room: room,
        startAt: DateTime.utc(2026, 12, 10, 10),
        hours: 3,
      ),
      1200,
    );
    expect(
      PricingUtils.roomCharge(
        studio: _studio(),
        room: room,
        startAt: DateTime.utc(2026, 12, 10, 2),
        hours: 2,
      ),
      1000,
    );
  });
}

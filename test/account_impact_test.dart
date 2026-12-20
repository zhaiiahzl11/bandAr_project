import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/account_impact.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:bandar_project/models/studio_model.dart';
import 'package:bandar_project/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

BookingModel _booking({
  required String id,
  required String musicianId,
  required String studioId,
  String status = BookingStatus.confirmed,
}) {
  final DateTime start = DateTime.now().toUtc().add(const Duration(days: 1));
  return BookingModel(
    id: id,
    musicianId: musicianId,
    musicianName: 'Ada',
    studioId: studioId,
    studioName: 'Novice',
    studioCity: 'Manila',
    roomId: 'r1',
    roomName: 'A',
    startAt: start,
    endAt: start.add(const Duration(hours: 2)),
    hours: 2,
    hourlyRate: 500,
    roomCharge: 1000,
    addonFees: 0,
    platformFee: 0,
    total: 1000,
    status: status,
  );
}

void main() {
  const UserModel musician = UserModel(
    uid: 'm1',
    name: 'Ada',
    email: 'ada@example.com',
    mobileNumber: '09171234567',
    role: UserRoles.musician,
    status: AccountStatus.active,
  );
  const UserModel owner = UserModel(
    uid: 'o1',
    name: 'Owner',
    email: 'owner@example.com',
    mobileNumber: '09170000000',
    role: UserRoles.admin,
    status: AccountStatus.active,
  );
  const StudioModel studio = StudioModel(
    id: 's1',
    ownerId: 'o1',
    name: 'Novice',
    address: '123 Street',
    city: 'Manila',
    contactNumber: '09170000000',
    houseRules: 'Keep it quiet',
    cancellationPolicy: '24h notice',
    status: StudioStatus.approved,
  );

  test('musician impact counts upcoming sessions and keeps history', () {
    final String text = AccountImpact.preview(
      user: musician,
      bookings: <BookingModel>[
        _booking(id: 'b1', musicianId: 'm1', studioId: 's1'),
        _booking(
          id: 'b2',
          musicianId: 'm1',
          studioId: 's1',
          status: BookingStatus.cancelled,
        ),
      ],
      studios: const <StudioModel>[studio],
      action: 'suspend',
    );
    expect(text, contains('1 upcoming or held session'));
    expect(text, contains('stay on record'));
  });

  test('owner impact names the linked studio', () {
    final String text = AccountImpact.preview(
      user: owner,
      bookings: <BookingModel>[
        _booking(id: 'b1', musicianId: 'm1', studioId: 's1'),
      ],
      studios: const <StudioModel>[studio],
      action: 'ban',
    );
    expect(text, contains('Novice stays on record'));
    expect(text, contains('1 upcoming or held session'));
    expect(text, contains('Booking history is kept'));
  });
}

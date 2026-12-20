import 'package:bandar_project/models/notification_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('legacy musician notices use musicianId as the inbox owner', () {
    const NotificationModel item = NotificationModel(
      id: 'n1',
      musicianId: 'm1',
      ownerId: 'o1',
      bookingId: 'b1',
      type: 'bookingAccepted',
      title: 'Accepted',
      message: 'Ready',
      read: false,
    );
    expect(item.inboxUid, 'm1');
    expect(item.isOwnerNotice, isFalse);
  });

  test('owner notices route to recipientUid', () {
    const NotificationModel item = NotificationModel(
      id: 'n2',
      musicianId: 'm1',
      ownerId: 'o1',
      recipientUid: 'o1',
      bookingId: 'b1',
      type: 'paymentSubmitted',
      title: 'Payment submitted',
      message: 'Review proof',
      read: false,
    );
    expect(item.inboxUid, 'o1');
    expect(item.isOwnerNotice, isTrue);
  });
}

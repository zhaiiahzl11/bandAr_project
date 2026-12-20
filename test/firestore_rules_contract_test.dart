import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late final String rules;

  setUpAll(() {
    rules = File('firestore.rules').readAsStringSync();
  });

  test('account close is additive and user docs cannot be deleted', () {
    expect(rules, contains('function selfAccountCloseAllowed(userId)'));
    expect(rules, contains("request.resource.data.status == 'closed'"));
    expect(rules, contains('allow delete: if false;'));
    expect(
      rules,
      contains('allow update: if selfProfileUpdateAllowed(userId)'),
    );
    expect(rules, contains('|| selfAccountCloseAllowed(userId)'));
  });

  test(
    'musician holds require approved studios, 1-12 hours, and mode match',
    () {
      expect(rules, contains('function validMusicianHoldCreate()'));
      expect(
        rules,
        contains(
          "request.resource.data.status in ['awaitingPayment', 'requested']",
        ),
      );
      expect(rules, contains('request.resource.data.hours >= 1'));
      expect(rules, contains('request.resource.data.hours <= 12'));
      expect(
        rules,
        contains("get(studioPath(studioId)).data.status == 'approved'"),
      );
      expect(
        rules,
        contains(
          "get(studioPath(studioId)).data.get('bookingMode', 'instant') == 'request'",
        ),
      );
      expect(rules, contains('allow create: if validMusicianHoldCreate();'));
      expect(rules, contains('allow delete: if false;'));
    },
  );

  test(
    'bookings stay readable only to the musician, owner, or Super Admin',
    () {
      expect(rules, contains('resource.data.musicianId == request.auth.uid'));
      expect(rules, contains('resource.data.ownerId == request.auth.uid'));
      expect(rules, contains('|| isSuperAdmin()'));
    },
  );

  test('payments require musician ownership and https proof', () {
    expect(
      rules,
      contains("request.resource.data.status == 'pendingVerification'"),
    );
    expect(
      rules,
      contains("request.resource.data.method in ['gcash', 'maya']"),
    );
    expect(
      rules,
      contains("request.resource.data.proofUrl.matches('https://.*')"),
    );
  });

  test('notification inbox rules cover musicianId and recipientUid', () {
    expect(
      rules,
      contains(
        'allow get: if signedIn() && !exists(notificationPath(notificationId))',
      ),
    );
    expect(rules, contains('resource.data.recipientUid == request.auth.uid'));
    expect(rules, contains("'bookingRequested'"));
    expect(rules, contains("'bookingCreated'"));
    expect(rules, contains("'paymentSubmitted'"));
    expect(rules, contains("'bookingCancelled'"));
    expect(rules, contains("'ownerSessionReminder'"));
    expect(
      rules,
      contains("request.resource.data.diff(resource.data).affectedKeys()"),
    );
    expect(rules, contains(".hasOnly(['read'])"));
  });

  test('Super Admin audit logs are append-only and actor-bound', () {
    expect(rules, contains('match /auditLogs/{logId}'));
    expect(rules, contains('allow read: if isSuperAdmin();'));
    expect(
      rules,
      contains('request.resource.data.actorUid == request.auth.uid'),
    );
    expect(rules, contains('allow update, delete: if false;'));
  });

  test('reviews can be created only for the musician completed booking', () {
    expect(
      rules,
      contains("get(bookingPath(reviewId)).data.status == 'completed'"),
    );
    expect(rules, contains('allow delete: if false;'));
  });
}

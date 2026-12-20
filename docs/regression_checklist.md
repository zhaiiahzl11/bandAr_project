# BandAr regression checklist

Use this after Phase 6 and before a release. Existing bookings, reviews, and user docs must keep working without a rewrite.

## Auth and accounts
- Musician can register, log in, and log out.
- Studio owner and Super Admin can log in to their homes.
- Suspended or banned accounts cannot use the app.
- Profile name/phone/photo updates do not change role or status.

## Musician booking
- Browse approved studios, filter, favorite, and open a studio.
- Instant book creates a 15-minute hold.
- Request-to-book stays requested until the owner accepts or declines.
- Payment proof upload moves the booking to pending verification.
- Cancel, rebook, review, dispute, and report review still work.

## Studio owner
- Hours, rooms, blocks, peak pricing, and calendar still save.
- Pending payments can be approved or rejected.
- Walk-in cash booking still records.
- Owner can reply to a review, mark no-show, and open a dispute.

## Super Admin
- Approve/reject/suspend studios.
- Suspend, ban, and reactivate users.
- Resolve disputes, hide/restore reviews, and read the audit log.
- Platform settings and reports still load.

## Notifications and FCM
- In-app notices still appear for payment, request, no-show, review reply, and session reminder.
- After allowing notifications, a new booking notice can arrive as a push when the app is backgrounded.
- Users without `fcmTokens` still receive in-app notices.
- Logout removes the current device token when possible.

## Offline
- Cached bookings and studio details remain visible offline.
- The offline banner appears when the device has no network.
- Writes made offline sync after reconnect, or show a retryable error.

## Lists and indexes
- Musician bookings, admin bookings, browse results, notifications, and Super Admin user/studio/moderation lists show Load more after 20 rows.
- Booking, favorite, review, payment, dispute, and notification queries do not fail with a missing-index error after indexes are deployed.

## Data safety
- Existing bookings keep their original status and payment fields.
- Existing reviews without `hidden` still show.
- Existing studios without coordinates still appear in browse.
- Peak/block pricing defaults do not change old hourly totals.

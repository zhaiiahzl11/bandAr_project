# BandAr codebase inventory

Source of truth: the Flutter and Firebase code in this repository. Items that cannot be confirmed from code alone are marked **UNVERIFIED**.

Roles in code: `musician`, `admin`, `superAdmin`. Paper names used later should map to these as Musician (Customer), Admin (Studio Owner), and Super Admin.

## 1. Shared entry screens

These screens are not role-specific.

| Route | Screen | Purpose |
|---|---|---|
| `/` | Splash | Waits for auth and onboarding, then routes onward. |
| `/onboarding` | Onboarding | Three intro pages. Shown only when onboarding is not complete. |
| `/login` | Sign in | Email and password sign-in. |
| `/register` | Create musician account | Public registration creates a Musician only. Studio owners are invited by the Super Admin. |
| `/forgot-password` | Forgot password | Sends a password-reset email. |
| `/verify-email` | Verify email | Required after sign-in until Firebase Auth reports the email as verified. |
| `/bootstrap-super-admin` | Bootstrap Super Admin | One-time first Super Admin setup, available only while `platform/meta` does not exist. |
| `/design-system` | Component gallery | Internal UI gallery. Reachable without the normal auth redirect. |

After sign-in, the app routes by role: Musician to `/musician`, Admin (Studio Owner) to `/admin`, Super Admin to `/super-admin`. Suspended, banned, or closed accounts are rejected at profile load.

## 2. Musician (Customer)

### Navigation

Bottom navigation has three items: **Browse**, **Bookings**, **Profile**.

`/musician/browse` redirects to `/musician`. Studio detail, booking, payment, confirmation, booking detail, edit profile, and settings open outside the bottom-nav shell.

### Screens

| Route | Screen | Purpose |
|---|---|---|
| `/musician` | Browse studios | Search approved studios, filter, sort, list or map, favorites, recently viewed. |
| `/musician/studio/:studioId` | Studio detail | Photos, address, booking mode, rating, description, house rules, cancellation policy, equipment, live availability, reviews. |
| `/musician/book/:studioId/:roomId` | Book session | Stepper: room, date/time, add-ons, bandmates and split count, review, confirm or send request. |
| `/musician/payment/:bookingId` | Payment | GCash or Maya proof: reference number and screenshot. |
| `/musician/confirm/:bookingId` | Booking confirmation | Shows request sent, hold, or payment-submitted state. |
| `/musician/bookings` | My bookings | Tabs: Upcoming and Past. |
| `/musician/bookings/:bookingId` | Booking detail | Status, payment, split share, calendar, share, pay, reschedule, cancel, review, dispute. |
| `/musician/profile` | Profile | Name, photo, settings entry, notifications. |
| `/musician/edit-profile` | Edit profile | Updates the musician profile, including photo upload. |
| `/musician/settings` | Settings | Appearance, language, notification toggles, sign out, delete account. |

### Features

| Feature | Status | Evidence |
|---|---|---|
| Browse approved studios | Working | `BrowseStudiosView` loads approved studios only. |
| Search studios, cities, gear | Working | Search hint and query filter. |
| City filter | Working | Cities come from approved studio records, not from the Super Admin city list. |
| Sort by lowest price, highest rating, nearest | Working | `BrowseSort`. |
| Filters: max hourly rate, minimum rating, equipment, distance, start hour | Working | Filter sheet. Distance options 5, 10, 25 km. Rating options 3, 4, 4.5. |
| Date filter | Working | Optional. Off by default. |
| Favorites | Working | Stored in `favorites`. |
| Recently viewed | Working | Local recently viewed list. |
| Near me / device location | Working | `geolocator`. Permission denial is handled in the browse flow. |
| List and map | Working | `flutter_map` with OpenStreetMap tiles. |
| Studio photos, rules, policy, live grid | Working | Studio detail. |
| Instant booking hold | Working | Creates `awaitingPayment` with a 15-minute hold, then opens Payment. |
| Request-to-book | Working | Creates `requested` with a 24-hour hold, then opens confirmation. Payment starts only after the owner accepts. |
| Add-ons, bandmates, split count | Working | Split is display-only. The musician still pays the studio the full total. |
| GCash / Maya proof | Working | Reference of at least 4 characters and an HTTPS screenshot URL. Status becomes `pendingVerification`. |
| Card or in-app wallet checkout | Not implemented | Payment form offers GCash and Maya only. `processBookingPayment` rejects automatic payment. |
| Studio GCash or Maya account number on the payment screen | Not implemented | Studio model has no payment-account fields. Musician studio detail and the payment screen do not show an account number. The studio contact number is stored and shown on the owner profile. |
| Cancel unpaid or requested booking | Working | Allowed for `awaitingPayment`, `paymentRejected`, and `requested`. Refund amount is 0. |
| Cancel confirmed booking before start | Working | Hold-to-confirm, reason required. Refund follows studio notice hours and refund percent. |
| Reschedule confirmed booking before start | Working | Recalculates room charge and keeps the original platform-fee ratio. |
| Review a completed session | Working | Rating 1–5 and comment up to 800 characters, one review per booking. |
| Report another user's review | Working | Creates a `reviewReports` record. |
| Open a booking dispute | Working | Musician or owner can open. Super Admin resolves or dismisses. |
| Add to calendar and share session | Working | Google Calendar URL and `share_plus`. |
| Rebook after completed, cancelled, declined, expired, or no-show | Working | My Bookings shows Rebook. Booking detail shows Rebook this room. |
| In-app notifications | Working | Bell, day groups, unread state, mark all read. |
| Push notifications | Partial | Client registers FCM tokens. Delivery depends on the `sendPushOnNotification` Cloud Function. On December 20, 2026, that function was not deployed on `bandar-studio-finder`. |
| Theme, language, alert toggles, delete account | Working | Shared settings screen. Language switches a limited label set: navigation, settings, and notifications. |

## 3. Admin (Studio Owner)

### Navigation

Bottom navigation, or a side rail on wide layouts, has four items: **Today**, **Calendar**, **Bookings**, **Studio**.

Settings and Insights are outside the four tabs. Today has Notifications, Insights, and Settings actions.

`/admin/reports`, `/admin/rooms`, and `/admin/schedule` redirect to Insights, Rooms, and Opening hours.

### Screens

| Route | Screen | Purpose |
|---|---|---|
| `/admin` | Today | Greeting, setup card, needs-attention items, today’s sessions, KPI cards, walk-in, insights entry. |
| `/admin/insights` | Insights | 7 / 30 / 90 day bookings, revenue, pending count, booking trend, peak hours, PDF export. |
| `/admin/calendar` | Calendar | Day and week grid, room chips, slot states, walk-in, block hours, pull to refresh. |
| `/admin/bookings` | Bookings | Redirects to Pending. |
| `/admin/bookings/pending` | Pending bookings | Requests, unpaid holds, payment review, rejected payments. |
| `/admin/bookings/confirmed` | Confirmed bookings | Confirmed and completed sessions, including past sessions that still need completed or no-show. |
| `/admin/bookings/cancelled` | Cancelled bookings | Cancelled, declined, and no-show records. |
| `/admin/bookings/all` | All bookings | Unfiltered owner list. |
| `/admin/studio` | Studio hub | Status, setup percent, links to profile, location, photos, rooms, hours, blocks, policies, booking mode, reviews. |
| `/admin/studio/profile` | Profile | Name, address, city, contact, description, house rules. New studios start as `pending`. |
| `/admin/studio/location` | Location | Map pin with OpenStreetMap. |
| `/admin/studio/photos` | Photos | Upload, reorder, and remove studio photos. First photo is the cover. |
| `/admin/studio/rooms` | Rooms and pricing | Rooms, hourly rate, capacity, add-ons, block hours and block rate, peak window and multipliers. |
| `/admin/studio/schedule` | Opening hours | Weekly open and close times, or closed. |
| `/admin/studio/blocks` | Blocked dates | Room-specific blocked periods. |
| `/admin/studio/policies` | Policies | Cancellation policy text, notice hours, refund percent. |
| `/admin/studio/booking-mode` | Booking mode | Instant or Request. |
| `/admin/studio/reviews` | Reviews | Read reviews and reply. |
| `/admin/settings` | Settings | Same account settings as other roles. |

### Features

| Feature | Status | Evidence |
|---|---|---|
| Create and edit studio profile | Working | Owner can update own studio. Status stays unchanged on owner edits. |
| Setup progress | Working | Checks details, description, photos, house rules, cancellation policy, weekly hours, map pin, and at least one active room. |
| Rooms CRUD | Working | Delete is blocked while the room still has active bookings. |
| Peak and off-peak pricing | Working | Peak window is start-inclusive and end-exclusive. |
| Block-hour package rate | Working | Used only when session hours equal `blockHours` and `blockRate` is greater than 0. |
| Weekly hours and blocked periods | Working | Hours and `scheduleBlocks`. |
| Instant vs request mode | Working | Stored on the studio. Missing value defaults to instant. |
| Accept or decline a request | Working | Accept moves `requested` to `awaitingPayment` with a new 15-minute hold. Decline requires a reason and sets `declined`. |
| Approve or reject payment proof | Working | Approve sets booking `confirmed` and payment `verified`. Reject requires a reason and sets `paymentRejected`. |
| Bulk approve or reject | Working | Pending list can select requested or pending-verification bookings. |
| Walk-in cash booking | Working | Owner creates a confirmed cash booking with `musicianId` `walk-in`, verified cash payment, and platform fee 0. |
| Mark completed or no-show | Working | Allowed only after the confirmed session start time. |
| Owner cancel | Working | Allowed for active statuses. Client fallback records refund amount 0. |
| Calendar day/week, block, walk-in | Working | Calendar view. |
| Insights and PDF export | Working | Export builds a PDF and, on Android/iOS, opens the share sheet. |
| Legacy reports screen | Not in current navigation | `AdminReportsView` still exists, but `/admin/reports` redirects to Insights. |
| Review reply | Working | Owner reply only. Rating and comment stay unchanged. |
| Notifications | Working | Owner inbox uses the same notification center. |

## 4. Super Admin

### Navigation

Bottom navigation or rail: **Home**, **Studios**, **Users**, **Moderate**, **Settings**.

Platform reports open from `/super-admin/reports`, outside the five tabs.

### Screens

| Route | Screen | Purpose |
|---|---|---|
| `/super-admin` | Platform overview | Counts, pending studio actions, audit-related overview, notifications. |
| `/super-admin/studios` | Studio verification | Filter and approve, reject, suspend, or reactivate studios. |
| `/super-admin/users` | User management | Search, filter, provision Admin or Super Admin accounts, suspend, ban, or reactivate. |
| `/super-admin/moderation` | Moderation | Disputes, reported reviews, audit log. |
| `/super-admin/settings` | Platform settings | Platform fee percent, city list, account settings. |
| `/super-admin/reports` | Platform reports | Date range, approved studios, active musicians, confirmed/completed bookings, amount paid, platform fee, per-studio totals, PDF export. |

### Features

| Feature | Status | Evidence |
|---|---|---|
| Approve, reject, suspend, reactivate studios | Working | Super Admin studio actions. Reject asks for a reason. |
| Provision owner and Super Admin accounts | Working | Users screen. Prefers `provisionPrivilegedAccount`. |
| Suspend, ban, reactivate users | Working | Cannot change own status. Shows an impact preview. |
| Platform fee and city list | Working | Saved to `platform/settings`. Fee is 0–100. |
| City list used by musician browse | Not implemented | Browse cities are distinct cities of approved studios. Owner city is a free-text field. |
| Resolve or dismiss disputes | Working | Requires a resolution note. |
| Dismiss or action reported reviews | Working | Can hide a review. |
| Audit log | Working | Super Admin read. Created on privileged actions. |
| Platform report and PDF export | Working | Report generation and PDF share/download. |
| Cloud Function enforcement | Partial | Client falls back to Firestore rules when a callable is unavailable. On December 20, 2026, `bandar-studio-finder` had no deployed functions. |

## 5. Booking lifecycle

Stored status values:

| Status | UI label | Meaning |
|---|---|---|
| `requested` | Requested | Request-to-book hold. Owner must accept or decline within 24 hours. |
| `awaitingPayment` | Awaiting payment | Instant hold, or accepted request. Musician has 15 minutes to submit proof. |
| `pendingVerification` | Pending | Proof submitted. Owner must verify. |
| `paymentRejected` | Rejected | Owner rejected the proof. Musician may resubmit. |
| `confirmed` | Confirmed | Payment verified, or walk-in cash recorded. |
| `completed` | Completed | Owner marked the ended confirmed session completed. |
| `cancelled` | Cancelled | Musician or owner cancelled. |
| `declined` | Declined | Owner declined a request. |
| `expired` | Expired | Hold or request timed out. |
| `noShow` | No-show | Owner marked a started confirmed session as no-show. |

Booking modes:

| Mode | First status | Who moves it next |
|---|---|---|
| Instant | `awaitingPayment` | Musician submits GCash or Maya proof. |
| Request | `requested` | Owner accepts to `awaitingPayment`, or declines to `declined`. |

Who can change status:

| From | To | Actor |
|---|---|---|
| none | `awaitingPayment` or `requested` | Musician, matching the studio booking mode. Studio must be approved. |
| none | `confirmed` | Admin (Studio Owner), walk-in cash only. |
| `requested` | `awaitingPayment` | Owner accept. |
| `requested` | `declined` | Owner, with reason. |
| `requested` | `cancelled` | Musician or owner. |
| `requested` or `awaitingPayment` | `expired` | System or client expiry after `holdExpiresAt`. A scheduled function `expireBookingHolds` exists in source. |
| `awaitingPayment` or `paymentRejected` | `pendingVerification` | Musician, with GCash or Maya reference and screenshot. |
| `awaitingPayment`, `paymentRejected`, `pendingVerification`, `confirmed`, `requested` | `cancelled` | Owner. |
| `pendingVerification` | `confirmed` | Owner payment approval. |
| `pendingVerification` | `paymentRejected` | Owner payment rejection. |
| `confirmed` | `cancelled` | Musician, only before start. Owner, while the booking is still active. |
| `confirmed` | `completed` or `noShow` | Owner, only after start. |

Session length is 1 to 12 whole hours. Slot locks are stored in `slotLocks`, one lock per room-hour.

A booking is confirmed only after the owner verifies payment, except walk-in cash, which the owner records as already verified.

## 6. Payment, fees, and refunds

| Item | Implemented behavior |
|---|---|
| Musician methods | GCash and Maya only. |
| Proof | Reference number and screenshot uploaded to Cloudinary. |
| Automatic wallet or card charge | Not implemented. |
| Owner verification | Required before `confirmed`. |
| Walk-in | Cash, recorded by the owner as verified. |
| Platform fee | Percent of room charge plus add-on fees, from `platform/settings`. Default in the empty settings model is 0. Walk-in fee is 0. |
| Total | `roomCharge + addonFees + platformFee`. |
| Refund record | On musician cancel of a confirmed booking: full stored total times refund percent if cancellation is at least the notice hours before start; otherwise 0. |
| Actual money return | Not implemented. The app stores `refundAmount` only. |
| Owner cancel refund | Client fallback stores 0. |
| Receipt PDF | Not implemented. Payment proof image can be viewed. |

## 7. Pricing

Room charge rules in `PricingUtils`:

1. If the room has `blockHours` and `blockRate`, and the session length equals `blockHours`, the room charge is the block rate.
2. Otherwise each hour uses `hourlyRate * studio.multiplierForHour(hour)` in the studio timezone, default Asia/Manila.
3. Peak hours are start-inclusive and end-exclusive. If peak start equals peak end, the off-peak multiplier is used.
4. Missing or non-positive multipliers behave as 1.

Add-on fees are a flat fee per selected add-on, added after the room charge.

## 8. Studio operations

| Area | Implemented behavior |
|---|---|
| Policies | Free-text cancellation policy, notice hours, refund percent 0–100. |
| House rules | Free text, shown on studio detail. |
| Schedule | Weekly hours per day, plus blocked periods per room. |
| Photos | Cloudinary upload. Order is stored in `imageUrls`. |
| Location | Latitude and longitude, pinned on a map. |
| Reviews | Musician review after a completed session. Owner reply. Users can report a review. Super Admin can moderate. |
| Approval | New studio status is `pending`. Musicians can book only `approved` studios. |

## 9. Notifications, reports, settings, account

In-app notification types include booking requested/created, payment submitted/approved/rejected, request accepted/declined, booking accepted/rejected, booking cancelled, session reminders, owner session reminders, no-show, and review reply.

Settings, stored on the device with SharedPreferences:

- Appearance: System, Light, Dark.
- Language: English or Filipino, for the limited copy table.
- Booking alerts master switch and per-type switches. Musician also has review-reply alerts.
- Sign out.
- Delete account: password re-entry, type-to-confirm, profile status set to `closed`, then Auth user delete is attempted.

Reports:

- Owner Insights exports `bandar-insights-{days}.pdf`.
- Super Admin reports export `bandar-platform-{date}.pdf`.
- PDF text uses `PHP` amounts because the built-in PDF fonts do not include the peso sign.
- A CSV builder still exists in `studio_analytics.dart`, but the current Export buttons call the PDF path.

## 10. Tech stack

From `pubspec.yaml` and code:

| Area | Actual choice |
|---|---|
| UI | Flutter, Material, Plus Jakarta Sans via `google_fonts` |
| State | Provider with `ChangeNotifier` controllers |
| Navigation | `go_router` |
| Auth | Firebase Auth, email/password, email verification |
| Database | Cloud Firestore |
| Functions | `cloud_functions`, region `asia-southeast1`. Source lives in `functions/`. |
| Push | `firebase_messaging` |
| Crash reporting | `firebase_crashlytics` |
| Images | `image_picker`, Cloudinary unsigned upload via `http`. `firebase_storage` is not a dependency. |
| Image display | `cached_network_image` |
| Maps | `flutter_map`, `latlong2`, OpenStreetMap tiles |
| Location | `geolocator` |
| Local settings | `shared_preferences` |
| Share and links | `share_plus`, `url_launcher` |
| Connectivity | `connectivity_plus`, offline banner |
| Dates and money | `intl` |
| PDF | App-written PDF generator. No PDF package in `pubspec.yaml`. |
| CSV package | None. CSV helper code remains unused by the current Export buttons. |
| Lottie | Not used. |
| Animation packages | None beyond Flutter’s own animation APIs. |
| Pagination | Client page window of 20 rows with Load more. Firestore booking watches can also apply a limit. |

Platforms present in the repo: Android, iOS, and web. Firebase has a registered iOS app, BandAr iOS, bundle id `com.example.bandarProject`. Whether an iOS build has been installed or submitted is **UNVERIFIED**.

Android application id is still `com.example.bandar_project`.

## 11. Security

| Control | Implemented behavior |
|---|---|
| Role source | Firestore `users/{uid}.role` and `status`. Clients cannot change their own role. |
| Public registration | Musician only. |
| Privileged accounts | Super Admin create path, preferably through Cloud Functions. |
| Studio visibility | Musicians read approved studios. Owners read their own. Super Admin reads all. |
| Booking access | Musician, owning studio owner, or Super Admin. |
| Double-booking | Hourly `slotLocks` claimed in a Firestore transaction. Cloud Function `createBookingHold` does the same on the server when available. |
| Hold expiry | Rules allow release after `holdExpiresAt`. |
| Payment trust | Client cannot mark a musician payment verified. Owner update is limited to `verified` or `rejected`. |
| Refund trust | Musician cancel of a confirmed booking must write the refund computed from studio notice and percent. |
| Storage rules | `storage.rules` still describes Firebase Storage paths, but the app uploads images to Cloudinary. |
| Rules deployment | On December 20, 2026, the live Firestore rules release matched the repository `firestore.rules` file. |
| Functions deployment | Callable and scheduled functions exist in source. On December 20, 2026, `bandar-studio-finder` had no deployed functions. The client is written to fall back when a callable is unavailable. |

## 12. Files present but not on the current owner navigation

These view files exist, but the current router does not open them as primary screens:

- `lib/views/admin/admin_dashboard_view.dart`
- `lib/views/admin/admin_home_module_view.dart`
- `lib/views/admin/admin_schedule_view.dart`
- `lib/views/admin/admin_reports_view.dart`
- `lib/views/musician/widgets/booking_checkout_sheet.dart`

They should not be described as current screens unless a later check finds another entry point.

# Screenshot checklist

Capture these from the running BandAr app. Do not substitute mock images. Each file is one screen. Use portrait phone captures unless a note says otherwise.

Bootstrap Super Admin is closed on the live project. `platform/meta` exists, Sign in does not show First-time Super Admin setup, and `/bootstrap-super-admin` returns to Sign in. Do not capture `shared_bootstrap_super_admin.png`.

Captured on December 20, 2026:
- Phone, owner session: `admin_today.png`, `admin_insights.png`, `admin_calendar.png`, `admin_bookings_pending.png`, `admin_bookings_confirmed.png`, `admin_bookings_cancelled.png`, `admin_bookings_all.png`, `admin_studio_hub.png`, `admin_studio_profile.png`, `admin_studio_location.png`, `admin_studio_photos.png`, `admin_studio_rooms.png`, `admin_studio_hours.png`, `admin_studio_blocks.png`, `admin_studio_policies.png`, `admin_studio_booking_mode.png`
- Web, signed out: `shared_splash.png`, `shared_onboarding.png`, `shared_login.png`, `shared_register.png`, `shared_forgot_password.png`

Live notes for the captured owner screens: Insights 7d showed the empty range state with Export. Pending was empty, so Approve selected was not visible. Confirmed listed Completed and Confirmed sessions. Location showed OpenStreetMap and a placement pin while the hub still said Not pinned. Blocked dates showed the empty state. Reviews showed None yet on the hub; the reviews screen itself was not captured because the phone disconnected.

Not captured: verify email, musician screens, remaining owner screens (`admin_studio_reviews.png`, `admin_walk_in.png`, `admin_settings.png`, `admin_notifications.png`), and all Super Admin screens. Those need a signed-in musician or Super Admin, or the phone reconnected as the owner.

| File name | Screen | Role | State to show |
|---|---|---|---|
| `shared_splash.png` | Splash | Shared | App just opened, logo and loading state visible. |
| `shared_onboarding.png` | Onboarding | Shared | First launch, one of the three intro pages, before sign-in. |
| `shared_login.png` | Sign in | Shared | Empty email and password fields, with Create account and Forgot password visible. |
| `shared_register.png` | Create musician account | Musician (Customer) | Registration form with name, email, mobile number, and password. |
| `shared_forgot_password.png` | Forgot password | Shared | Email field ready to send a reset message. |
| `shared_verify_email.png` | Verify email | Shared | Signed-in account whose email is not yet verified. |
| `shared_bootstrap_super_admin.png` | Bootstrap Super Admin | Super Admin | Closed on the live project. Do not capture. |
| `musician_browse.png` | Browse studios | Musician (Customer) | Approved studio list, search field, Recently viewed when present, Near me, and bottom tabs Browse, Bookings, Profile. |
| `musician_browse_map.png` | Browse map | Musician (Customer) | Map toggle on, with studio markers above the list. |
| `musician_browse_filters.png` | Browse filters | Musician (Customer) | Filter sheet open, showing city, rate, rating, equipment, distance, or start hour. |
| `musician_studio.png` | Studio detail | Musician (Customer) | Approved studio with photos, rooms, house rules, cancellation policy, and live availability. |
| `musician_book_review.png` | Book session | Musician (Customer) | Review step with room, time, hours, add-ons, and total including platform fee. |
| `musician_payment.png` | Payment | Musician (Customer) | Awaiting payment hold, GCash or Maya selected, reference field, and screenshot upload. |
| `musician_confirm_hold.png` | Booking confirmation | Musician (Customer) | Instant-mode booking showing Hold created. |
| `musician_confirm_request.png` | Booking confirmation | Musician (Customer) | Request-mode booking showing Request sent. |
| `musician_confirm_pending.png` | Booking confirmation | Musician (Customer) | After proof submit, showing Payment submitted. |
| `musician_bookings_upcoming.png` | My bookings | Musician (Customer) | Upcoming tab with at least one booking and a visible status label. |
| `musician_bookings_empty.png` | Empty bookings | Musician (Customer) | Upcoming or Past tab with the empty-state message. |
| `musician_booking_detail.png` | Booking detail | Musician (Customer) | Confirmed upcoming booking with reschedule and cancel actions. |
| `musician_profile.png` | Profile | Musician (Customer) | Musician name, photo, and settings entry. |
| `musician_edit_profile.png` | Edit profile | Musician (Customer) | Profile form open for editing. |
| `musician_settings.png` | Settings | Musician (Customer) | Appearance, language, notification switches, sign out, and delete account. |
| `musician_notifications.png` | Notifications | Musician (Customer) | Notification list with at least one unread or read item. |
| `admin_today.png` | Today | Admin (Studio Owner) | Greeting, today’s sessions or empty state, and Walk-in action. |
| `admin_insights.png` | Insights | Admin (Studio Owner) | 7d, 30d, or 90d selected, with totals and Export visible. |
| `admin_calendar.png` | Calendar | Admin (Studio Owner) | Day or week grid with room chips and at least one occupied or open slot. |
| `admin_bookings_pending.png` | Pending bookings | Admin (Studio Owner) | At least one Requested, Awaiting payment, Pending, or Rejected booking. If more than one can be selected, show Approve selected. |
| `admin_bookings_confirmed.png` | Confirmed bookings | Admin (Studio Owner) | Confirmed list with at least 2 bookings. |
| `admin_bookings_cancelled.png` | Cancelled bookings | Admin (Studio Owner) | Cancelled, Declined, or No-show records, or the empty state if none exist. |
| `admin_bookings_all.png` | All bookings | Admin (Studio Owner) | Unfiltered owner list. |
| `admin_studio_hub.png` | Studio hub | Admin (Studio Owner) | Status, setup progress, and links to studio sections. |
| `admin_studio_profile.png` | Studio profile | Admin (Studio Owner) | Name, address, city, contact, description, and house rules. |
| `admin_studio_location.png` | Studio location | Admin (Studio Owner) | Map pin on OpenStreetMap. |
| `admin_studio_photos.png` | Studio photos | Admin (Studio Owner) | At least one uploaded photo, with the first photo as cover. |
| `admin_studio_rooms.png` | Rooms and pricing | Admin (Studio Owner) | At least one room with hourly rate, plus peak or block pricing if saved. |
| `admin_studio_hours.png` | Opening hours | Admin (Studio Owner) | Weekly open and close times. |
| `admin_studio_blocks.png` | Blocked dates | Admin (Studio Owner) | At least one blocked period, or the empty state. |
| `admin_studio_policies.png` | Policies | Admin (Studio Owner) | Cancellation text, notice hours, and refund percent. |
| `admin_studio_booking_mode.png` | Booking mode | Admin (Studio Owner) | Instant or Request selected. |
| `admin_studio_reviews.png` | Studio reviews | Admin (Studio Owner) | At least one review, with reply if one exists. |
| `admin_walk_in.png` | Walk-in cash | Admin (Studio Owner) | Walk-in sheet with musician name, room, date, and hours. |
| `admin_settings.png` | Settings | Admin (Studio Owner) | Same account settings used by the other roles. |
| `admin_notifications.png` | Notifications | Admin (Studio Owner) | Owner notification list. |
| `super_admin_home.png` | Platform overview | Super Admin | Counts and pending studio actions. |
| `super_admin_studios.png` | Studio verification | Super Admin | Studio list with Approve, Reject, Suspend, or Reactivate visible. |
| `super_admin_users.png` | User management | Super Admin | User list and the control that provisions an Admin (Studio Owner) account. |
| `super_admin_moderation.png` | Moderation | Super Admin | Disputes, reported reviews, or audit log. |
| `super_admin_settings.png` | Platform settings | Super Admin | Platform fee and city list. |
| `super_admin_reports.png` | Platform reports | Super Admin | Date range, totals, per-studio lines, and Export. |
| `super_admin_notifications.png` | Notifications | Super Admin | Super Admin notification list, if the bell is shown on Home. |

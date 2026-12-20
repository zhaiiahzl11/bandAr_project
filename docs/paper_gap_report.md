# Paper gap report

Comparison of the original Chapters 1 and 2 with `docs/app_inventory.md`.

Original source: `chap1and2_Lestojas.docx.pdf` in the project folder, and the same paper at `C:\Users\lesto\Downloads\chap1and2_Lestojas.docx.pdf`. A separate `.docx` file was not found.

The PDF text extraction did not include the figures for the use case diagram, the conceptual framework, or the Gantt chart. Those figure contents are marked **UNVERIFIED**. The surrounding prose is compared below.

Action values: Keep / Rewrite / Remove / Add.

## Chapter 1

| Section | What the paper says | What the app actually does | Action |
|---|---|---|---|
| I. Introduction | BandAr is a Flutter app where musicians search, view studio profiles, compare rates and facilities, check schedules, and reserve a time slot. | This is true. The app also has three roles, owner schedule tools, and a Super Admin. The introduction does not need to list every feature, but it should not imply that booking ends at reservation alone. | Keep |
| I. Introduction | Information is scattered across social media and messaging, and owners still use manual booking. | This is a problem statement, not a code claim. The built app does combine search, booking, and schedule management. | Keep |
| II. Purpose and Value Proposition | Musicians search and book. Owners manage listings and reservations. Features named: real-time availability, booking management, payment tracking. | Those three features exist. Payment tracking is proof review, not an automatic wallet or card charge. The purpose section should say payment proof and owner verification. | Rewrite |
| II. Purpose and Value Proposition | The app saves time and supports owners in running the business. | Acceptable as purpose language if it stays tied to the built tools: Today, Calendar, Bookings, Insights, and studio setup. | Keep |
| III. Target Audience | Primary users are musicians and bands. The app also serves studio owners and managers. | True. The paper omits the Super Admin as a user of the system. | Add |
| III. Target Audience | Users need rates, schedules, and facilities. | True. Facilities appear as room equipment add-ons, photos, house rules, and map location. | Keep |
| IV.1 Studio Listing and Management | Owners create and update profile, photos, rates, location, equipment, and operating hours. Widgets named: Form, TextFormField, Card. | True, and broader. The owner Studio hub also covers map pin, photo order, peak pricing, block rates, booking mode, policies, blocked periods, reviews, and setup progress. Current screens use the app design-system fields and cards, not only raw `Form` and `Card`. | Rewrite |
| IV.2 Search and Discovery | Keyword search and filters for location, price, and facilities. ListView and GridView. Detail page with facilities, rates, and schedule. | Search and filters exist. Results use a list and an optional map, not a GridView. Filters also include city, rating, distance, date, start hour, favorites, and Near me. Sort options are lowest price, highest rating, and nearest. | Rewrite |
| IV.3 Booking and Scheduling | User selects studio, date, and time, submits a booking, sees a calendar and time-slot picker, then receives a summary and confirmation. | The flow is a stepper. Instant mode creates a 15-minute `awaitingPayment` hold and opens Payment. Request mode creates a `requested` hold for 24 hours and does not open payment until the owner accepts. Confirmation is not the same as a confirmed booking. | Rewrite |
| IV.4 Booking Management | Musicians view upcoming and past bookings and can cancel or reschedule. Owners review, approve, or decline requests and track schedules. | True, with more statuses: Requested, Awaiting payment, Pending, Rejected, Confirmed, Completed, Cancelled, Declined, Expired, No-show. Owners also verify payment, record walk-in cash, and mark no-show. Owners use Calendar as well as Bookings. | Rewrite |
| IV.5 Payment Management | Users are guided through available payment options, receive confirmation once payment is completed, and owners monitor payment status. | Musician methods are GCash and Maya. The musician submits a reference number and screenshot. Status becomes Pending. The owner approves or rejects the proof. The booking becomes Confirmed only after owner approval. There is no card checkout and no automatic wallet charge. Walk-in cash is recorded by the owner. The app stores payment records and proof images. It does not generate a payment receipt PDF. | Rewrite |
| V. Technical Feasibility | Flutter can target Android and iOS from one codebase. | The repo contains Android and web targets. An iOS project was not confirmed in the inventory. **UNVERIFIED** whether iOS is a submitted target. Rewrite the platform claim to the targets actually present, or mark iOS as **UNVERIFIED**. | Rewrite |
| V. Technical Feasibility | Widgets named: Scaffold, AppBar, ListView, GridView, Navigator. | Scaffold, ListView, and app bars are used. Navigation is `go_router`, not raw Navigator as the main router. Musician browse is a list plus map, not GridView. | Rewrite |
| V. Technical Feasibility | State management such as Provider. | Provider with `ChangeNotifier` is the actual state management. | Keep |
| V. Technical Feasibility | Firebase Authentication, Cloud Firestore, and Firebase Storage for studio images. | Auth and Firestore are used. Image upload uses Cloudinary. `firebase_storage` is not in `pubspec.yaml`. `storage.rules` still exists, but the app does not upload through Firebase Storage. | Rewrite |
| V. Technical Feasibility | Firestore transactions prevent booking conflicts. Pagination and image caching improve loading. Role-based access rules protect data. | Transactions and `slotLocks` are used. Client lists use a 20-row page window. Images use `cached_network_image`. Firestore rules check role and account status. Cloud Functions exist in source, with client fallbacks. Live deployment of functions and rules is **UNVERIFIED**. | Rewrite |
| V. Technical Feasibility | Challenges listed: double booking, delayed schedule updates, slow images, account and payment security. | These challenges match the code. Add hold expiry, payment-proof review, and the function-or-fallback path. | Rewrite |
| Chapter 1, missing | The paper does not name Super Admin platform control, notifications, reviews, walk-in booking, peak pricing, refunds, maps, or account deletion. | These are implemented and should be added where they belong: audience, core functions, or technical feasibility. | Add |

## Chapter 2

| Section | What the paper says | What the app actually does | Action |
|---|---|---|---|
| VI. Wireframe intro | Each wireframe is one screen. | Keep the caption style. The screen list must be replaced with the screens that exist now. | Keep |
| VI. Loading Page | Shown when the app opens, before login. | Splash exists. First launch can also show Onboarding before login. Email verification can appear after sign-in. | Rewrite |
| VI. Login Page | All three roles sign in here. | True. Login also links to Register, Forgot password, and first-time Super Admin setup when bootstrap is still open. | Rewrite |
| VI. Register Page | Musician creates an account. Owner accounts are issued by the Super Admin. | True. Registration also requires email verification before the role home opens. | Rewrite |
| VI. Home Page (Musician) | After login the musician can browse, open bookings, or edit the profile. | Musician shell tabs are Browse, Bookings, and Profile. Browse is the home screen. | Rewrite |
| VI. Browse Studios | Search by date, time, and city. Cards show Super Admin approved studios. | Browse can search without a date. Date filter is optional. City, text search, filters, sort, favorites, Near me, list, and map are present. Only approved studios are listed. | Rewrite |
| VI. Studio Page | Shows rooms, hourly rate, house rules, and cancellation policy. Booking starts from a room. | Also shows photos, address, booking mode, rating, description, equipment, live availability, and reviews. | Rewrite |
| VI. Book a Session | Chooses date, start time, hours, and add-on. Total shown before payment. | Also chooses room, bandmates, and split count. Instant mode continues to payment. Request mode sends a request first. Platform fee is included in the total. | Rewrite |
| VI. Payment Page | Musician pays the total. Booking is confirmed only after payment succeeds. A declined payment releases the time. | Musician chooses GCash or Maya, enters a reference, and uploads a screenshot. Status becomes Pending, not Confirmed. Owner approval confirms the booking. Owner rejection sets Rejected and lets the musician resubmit. An unpaid hold expires after 15 minutes and releases the slot. | Rewrite |
| VI. My Bookings | Upcoming and past sessions. Musician can open one to move or cancel it. | True. Detail also supports payment continuation, review, dispute, calendar, and share. | Rewrite |
| VI. Empty Bookings | Message when the musician has no sessions. | Empty states exist for upcoming and past lists. | Keep |
| VI. Dashboard (Studio Owner) | Owner sees rooms, today’s sessions, upcoming bookings, and amount paid. | Current home is Today: greeting, setup card, needs attention, today’s sessions, KPI cards, walk-in, Insights. Rooms are under Studio. | Rewrite |
| VI. Studio Profile | Owner saves name, city, contact, house rules, and cancellation policy. New studio stays pending. | Profile saves name, address, city, contact, description, and house rules. Cancellation policy, notice hours, and refund percent are on Policies. New studio status is pending. | Rewrite |
| VI. Rooms and Rates | Room capacity, hourly rate, and equipment add-on fee. | Also block hours, block rate, peak window, and peak/off-peak multipliers. A room with active bookings cannot be deleted. | Rewrite |
| VI. Schedule | Open and close time per day, and blocked periods. | Opening hours and Blocked dates are separate Studio screens. Calendar also shows the day and week grid. | Rewrite |
| VI. Bookings (Studio Owner) | Owner reviews bookings, marks completed, or cancels with a reason. | Bookings has Pending, Confirmed, Cancelled, and All. Owner can accept or decline requests, approve or reject payment, cancel, complete, mark no-show, and record a walk-in. | Rewrite |
| VI. Reports (Studio Owner) | Owner reads confirmed bookings, cancellations, and amount paid for a chosen date range. | `/admin/reports` redirects to Insights. Insights uses 7, 30, or 90 days, shows bookings, revenue, pending, trend, and peak hours, and exports a PDF. | Rewrite |
| VI. Studios (Super Admin) | Approve a pending studio or suspend it. | Super Admin can approve, reject, suspend, or reactivate. | Rewrite |
| VI. Users (Super Admin) | Issue an owner account. Suspend or reactivate a musician or owner. | Also issues another Super Admin, can ban, and shows an impact preview. | Rewrite |
| VI. Platform Settings | Super Admin sets the platform fee and the cities a musician can search. | Super Admin can save the fee and a city list. Musician browse cities come from approved studio cities. Owner city is free text. The settings city list is not the browse filter source. | Rewrite |
| VI. Platform Reports | Super Admin reads bookings, active studios, and platform fee across studios. | Report shows approved studios, active musicians, confirmed/completed bookings, amount paid, platform fee, and a line per studio. Export is PDF. | Rewrite |
| VI. Missing screens | The wireframe list stops at the screens above. | Missing from the paper: onboarding, forgot password, email verification, bootstrap Super Admin, musician payment confirmation, booking detail, profile, settings, notifications, owner Calendar, Studio hub, location, photos, policies, booking mode, reviews, Insights, Super Admin Home, and Moderation. | Add |
| VII. Manual intro | Musician searches, books, and pays. Owner runs one studio. Super Admin approves studios and reads the platform. | True at a high level. The step text must follow the real screens and statuses. | Rewrite |
| VII. Step 1 Login | Loading, then login. Musician registers. Owner and Super Admin accounts are issued. Role home opens after sign-in. | Also: onboarding on first launch, forgot password, email verification, and bootstrap Super Admin. Suspended, banned, or closed accounts are refused. | Rewrite |
| VII. Step 2 Home | Musician home: Browse, Bookings, Profile. Owner home: Studio Profile, Rooms, Schedule, Bookings, Reports. Super Admin home: Studios, Users, Platform Settings, Platform Reports. | Musician tabs match Browse, Bookings, Profile. Owner tabs are Today, Calendar, Bookings, Studio. Settings and Insights are outside those tabs. Super Admin tabs are Home, Studios, Users, Moderate, Settings. Platform Reports is a separate screen. | Rewrite |
| VII. Step 3 Browsing | Musician enters date, start time, and city, and may enter a maximum rate. List shows approved studios with a free room. | Date and start hour are optional filters. Search, rating, equipment, distance, favorites, and map also exist. A studio with no free room for a chosen date can still appear depending on the active filters. **UNVERIFIED** as a blanket claim that every listed studio has a free room unless the date filter is on. | Rewrite |
| VII. Step 4 Booking | Musician selects room, date, start, hours, and add-ons. App checks hours and other bookings, shows charges and total, then continues to payment. | True for instant mode, after the hold is created. Request mode sends a request and waits for owner acceptance before payment. Total includes platform fee. | Rewrite |
| VII. Step 5 Payment | Musician submits payment. Success stores a receipt, marks Confirmed, and shows confirmation. Decline releases the slot and saves no confirmed booking. | Submitting proof marks the booking Pending. Confirmation of payment is the owner’s approval. Rejection does not immediately mean the slot is free; the musician can resubmit. Expiry or cancellation releases the slot. No receipt PDF is stored. The proof screenshot can be viewed. | Rewrite |
| VII. Step 6 Manage booking | Upcoming and past lists. Upcoming booking can be moved when policy allows, or cancelled. Refund follows studio policy and may be zero. | Reschedule is allowed for a confirmed booking before start, if the new time is free. Cancel is allowed for requested, awaiting payment, rejected payment, and confirmed-before-start. Confirmed cancel uses notice hours and refund percent. The app stores the refund amount. It does not send the money back. | Rewrite |
| VII. Step 7 Owner and Super Admin | Owner uses Studio Profile, Rooms and Rates, Schedule, Bookings, and Reports. Super Admin uses Studios, Users, Platform Settings, and Platform Reports. | Owner uses Today, Calendar, Bookings, Studio hub and its sections, Insights, and Settings. Super Admin uses Home, Studios, Users, Moderation, Settings, and Platform Reports. | Rewrite |
| VIII. Use Case Diagram | Three actors. Log In and Manage Profile are shared. Book a Session includes Pay for a Booking, and the booking is confirmed only after the musician pays. | Three actors are correct. Paying submits proof. Confirmation happens after owner verification, except walk-in cash recorded by the owner. The include relationship should be rewritten. The figure itself was not extractable from the PDF. **UNVERIFIED** | Rewrite |
| VIII. Use cases implied by the manual | Search, book, pay, manage bookings, manage studio, approve studios, manage users, settings, reports. | Add request-to-book, verify payment, walk-in, calendar, reviews, disputes, notifications, Insights PDF export, moderation, and account deletion. | Add |
| IX. Conceptual Framework | Heading only in the extracted text. Inputs, processes, and outputs were not readable. **UNVERIFIED** | The revised chapter must describe real inputs, processes, and outputs per role. Do not copy an unread figure. | Rewrite |
| X. Gantt Chart | Schedule runs from October 5, 2026 through December 14, 2026. Planning and interface first, then Flutter setup, browsing, payment, owner screens, super admin screens, testing, and documentation. The task table and figure were not readable. **UNVERIFIED** | Keep the date range. Task names that say payment success, owner Reports, or owner home as Studio Profile / Rooms / Schedule / Bookings / Reports should be renamed to the built work: payment proof, Insights, Today, Calendar, Studio. | Rewrite |
| XI. Test intro | White-box, black-box, functional, and non-functional tables. Actual Result and Pass/Fail stay blank. | Keep that method and those blank columns. Rewrite expected results that describe payment success, receipts, or old screen names. | Rewrite |
| XI. WB-MUS001 | Login checks email, password, role, and account status. | Still valid. Add email verification if the test is meant to cover the full sign-in gate. | Rewrite |
| XI. WB-MUS002 | Overlapping block is refused. Later free block is stored. | Still valid. The stored status for instant mode is Awaiting payment, not Confirmed. | Rewrite |
| XI. WB-MUS003 | Successful payment confirms the booking. Declined payment releases the time. | Submitting proof sets Pending verification. Owner approval confirms. Owner rejection sets Rejected. Slot release happens on expiry, cancel, or decline, not merely because proof was submitted. | Rewrite |
| XI. WB-ADM001 | A block over an upcoming booking is refused and the booking is named. A free block is saved and cannot be booked. | Block save checks conflicts. Whether the conflict message names the booking should be checked against `AdminCalendar.rangeConflict` before the revised expected result is finalized. **UNVERIFIED** | Rewrite |
| XI. WB-ADM002 | Room saves with hourly rate. Zero rate is rejected. | Still valid. | Keep |
| XI. WB-SUP001 | Approve makes a studio searchable. Suspend removes it from new searches. | Still valid. Status labels in the app are Pending, Approved, Rejected, and Suspended. | Keep |
| XI. WB-SUP002 | Suspended account cannot sign in. Reactivation allows login. | Still valid. Ban and closed account should be separate if tested. | Keep |
| XI. BB-MUS001 | Musician login opens musician home. | True after email verification. | Rewrite |
| XI. BB-MUS002 | Browse by date, start time, and city, then open studio details. | Date and time are optional. Studio page shows more than rooms, rates, rules, and policy. | Rewrite |
| XI. BB-MUS003 | Confirm booking continues to payment. Taken time is refused. | True for instant mode. Request mode continues to a request confirmation, not payment. | Rewrite |
| XI. BB-MUS004 | Payment confirms the booking and shows a receipt. My Bookings lists Confirmed. | Proof submission shows Pending. Confirmed appears after owner approval. No receipt screen exists. | Rewrite |
| XI. BB-MUS005 | Musician can view, move, or cancel a booking. | Still valid for a confirmed upcoming booking, with the real reschedule and refund rules. | Rewrite |
| XI. BB-ADM001 | Owner login opens the studio dashboard. | Owner login opens Today. | Rewrite |
| XI. BB-ADM002 | Owner saves profile. New studio stays pending. | Still valid. Cancellation policy is saved on Policies, not only on Profile. | Rewrite |
| XI. BB-ADM003 | Owner adds a room, rate, and add-on. | Still valid. Peak and block pricing can be added as a separate case. | Keep |
| XI. BB-ADM004 | Owner sees only this studio’s bookings and can cancel with a reason. | Still valid. Add payment approval and request handling if those are in scope. | Rewrite |
| XI. BB-ADM005 | Owner opens Reports, chooses a start and end date, and reads totals. A reversed range is refused. | Owner analytics are Insights with 7, 30, or 90 days, plus PDF export. The old Reports date-range screen is not on the current route. | Rewrite |
| XI. BB-SUP001 | Super Admin login opens the platform console. | True. Home is Platform overview. | Keep |
| XI. BB-SUP002 | Approve and suspend a studio. | Still valid. | Keep |
| XI. BB-SUP003 | Super Admin issues an owner account. | Still valid. The new owner must verify email if that account is unverified. **UNVERIFIED** for provisioned accounts. | Rewrite |
| XI. BB-SUP004 | Platform report totals every studio for chosen dates. | Still valid. Add PDF export if the case should cover the current Export action. | Rewrite |
| XI. FN-001 | Search, book, pay, then both sides see Confirmed with a receipt. | After pay, the musician sees Pending. Owner approval makes it Confirmed. No receipt. | Rewrite |
| XI. FN-002 | Cancel frees the slot for another musician. | Still valid after cancellation releases the locks. | Keep |
| XI. FN-003 | Pending studio cannot be booked, then appears after approval. | Still valid. | Keep |
| XI. NF-001 | Search finishes within 3 seconds. | This is a performance target, not a measured result. Keep the blank Actual Result. Do not treat 3 seconds as a proven figure. | Keep |
| XI. NF-002 | Password shorter than 8 is refused. Profile does not show the password. | Minimum length 8 is in `AppConstants`. | Keep |
| XI. NF-003 | Musician screens fit a phone in portrait. | Still a valid layout check. Owner screens can be added. | Rewrite |
| XI. Missing cases | No cases for walk-in, instant vs request, GCash/Maya proof, no-show, refund rule, notifications, PDF export, or Insights. | These features exist and need cases. Actual Result and Pass/Fail must stay blank. | Add |
| References | Flutter docs, Firebase docs, Cloudinary docs, Lottie for Flutter, and Fielding’s REST dissertation. | Flutter, Firebase, and Cloudinary match the code. Lottie is not in `pubspec.yaml` and should be removed. Fielding is not tied to a library the app imports. Provider, go_router, Cloud Firestore, Cloud Functions, Cloudinary upload via HTTP, flutter_map, and the other packages in `pubspec.yaml` are missing. | Rewrite |

## Items the paper promises that the app does not deliver

| Promise | App behavior |
|---|---|
| Payment success confirms the booking and stores a receipt | Proof submission sets Pending. Owner verification confirms. No receipt PDF. |
| Declined payment releases the time and saves no confirmed booking | Owner rejection sets Rejected. The musician can resubmit. The slot is released by expiry, cancel, or decline. |
| Firebase Storage stores studio images | Uploads go to Cloudinary. |
| Lottie | Not used. |
| GridView studio results | Browse uses a list and an optional map. |
| Owner home lists Studio Profile, Rooms, Schedule, Bookings, and Reports | Owner tabs are Today, Calendar, Bookings, and Studio. |
| Owner Reports with a free start and end date | Owner analytics are Insights, with 7, 30, or 90 days and PDF export. |
| Super Admin city list controls musician search | Browse cities come from approved studios. |
| iOS as a stated target | **UNVERIFIED** in this inventory. |
| Card or wallet wording | The extracted paper text does not use the phrase “card or wallet.” It does say payment succeeds, payment is declined, and a receipt is stored. Those statements still do not match the proof-and-verify flow. |

## Features in the app and missing from the paper

- Onboarding, forgot password, email verification, bootstrap Super Admin
- Favorites, recently viewed, Near me, map, rating and distance filters
- Instant booking versus request-to-book
- 15-minute payment hold and 24-hour request hold
- GCash and Maya proof, owner approval or rejection
- Walk-in cash booking
- Peak and off-peak multipliers, block-hour rate
- Cancellation notice and refund percent, with refund amount stored only
- No-show and completed session close
- Reviews, review replies, review reports, disputes
- In-app notifications and optional push
- Owner Today, Calendar, setup progress, Insights, PDF export
- Super Admin moderation and audit log
- Theme, language, notification toggles, delete account
- Cloud Functions with Firestore fallback
- Cloudinary image upload

## Notes for the revision

- Use the role names Musician (Customer), Admin (Studio Owner), and Super Admin.
- Use the status labels Requested, Awaiting payment, Pending, Rejected, Confirmed, Completed, Cancelled, Declined, Expired, and No-show.
- Do not claim that a booking is Confirmed at the moment the musician submits payment.
- Do not claim that the Super Admin city list is the musician city filter.
- Leave every test Actual Result and Pass/Fail blank.

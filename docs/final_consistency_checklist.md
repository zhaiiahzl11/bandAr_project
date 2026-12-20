# Final consistency checklist

Checked documents: `docs/Chapter1_revised.md`, `docs/Chapter2_revised.md`, `docs/screenshot_checklist.md`, `docs/app_inventory.md`, and the Flutter/Firebase code.

Result: the revised chapters, screenshot list, use cases, framework, and test tables now describe the same built features. Remaining items are live-project checks, not missing paper sections.

App source was not changed for this check.

## 1. Chapter 1 features in Chapter 2 and in the code

| Chapter 1 feature | Chapter 2 | Code | Status |
|---|---|---|---|
| Musician search, studio detail, booking | Wireframes, manual Steps 3–4, use cases, BB-MUS002, BB-MUS003 | `BrowseStudiosView`, `StudioDetailView`, `BookSessionView` | Match |
| Recently viewed, Near me, favorites, map | Browse wireframe, manual Step 3, use cases, BB-MUS008 | Browse screen | Match |
| Instant hold, 15 minutes, Awaiting payment | Manual Steps 4–5, WB-MUS002, BB-MUS003, Hold created screenshot slot | Instant booking path | Match |
| Request hold, 24 hours, Requested | Manual Step 4, WB-MUS004, BB-MUS006, FN-004 | Request booking path | Match |
| GCash or Maya proof, Pending, owner approval | Manual Step 5, WB-MUS003, WB-ADM003, BB-MUS004, FN-001 | Payment form and payment repository | Match |
| Walk-in cash, Confirmed | Wireframe, manual Step 7, WB-ADM004, BB-ADM006, FN-005 | Walk-in sheet | Match |
| Cancel, reschedule, stored refund amount, rebook | Manual Step 6, WB-MUS005, BB-MUS005, BB-MUS009, FN-002 | Booking detail and My Bookings | Match |
| Status labels Requested through No-show | Manual Step 6 | Booking status labels | Match |
| Owner Today, Calendar, Bookings, Studio, Insights | Wireframes, manual Steps 2 and 7, BB-ADM001, BB-ADM005 | Admin shell and routes | Match |
| Bulk approve or reject | Bookings wireframe, manual Step 7, BB-ADM008 | Pending list selection | Match |
| Mark Completed or No-show | Manual Step 7, BB-ADM007, BB-ADM009 | Owner booking actions | Match |
| Studio profile, location, photos, rooms, hours, blocks, policies, booking mode, reviews | Wireframes and manual Step 7 | Admin studio routes | Match |
| Peak and block pricing | Chapter 1 pricing rules; Rooms and Rates wireframe | `PricingUtils` | Present. No separate test case. |
| Super Admin studios, users, settings, reports, Moderation | Wireframes, manual Step 7, WB-SUP001, BB-SUP002 to BB-SUP005 | Super Admin routes | Match |
| Super Admin city list is not the browse city source | Chapter 1 Search; Chapter 2 Platform Settings wireframe | Browse cities from approved studios | Match |
| Notifications, reviews, disputes, settings, delete account | Wireframes, use cases, BB-MUS007, BB-SUP005 | Notification center, reviews, disputes, settings | Present. Delete account, theme, language, review submit, and dispute open still have no dedicated test case. |
| Cloudinary uploads | Chapter 1 technical section; Chapter 2 framework | Image upload repository | Match |
| Push notification delivery | Chapter 1 states the function is not deployed | Client registers FCM tokens; function exists in source | Live `bandar-studio-finder` had no deployed functions on December 20, 2026. In-app notices remain. |

## 2. Manual screens and screenshot slots

Every screen named in the Chapter 2 manual and wireframes has a checklist row.

| Screen group | Screenshot slots | Status |
|---|---|---|
| Shared entry screens, including Hold created confirmation | `shared_*.png`, `musician_confirm_hold.png` | Splash, onboarding, login, register, and forgot password captured from the web build. Verify email and musician confirmation screens are not captured. |
| Musician screens | `musician_*.png` | Not captured. The phone was signed in as the owner, and no musician credentials were available. |
| Owner screens, including notifications | `admin_*.png` | Today, Insights, Calendar, Bookings, and most Studio screens captured from the phone. Reviews, walk-in, settings, and notifications were not captured after the phone disconnected. |
| Super Admin screens, including notifications and Moderation | `super_admin_*.png` | Not captured. Super Admin credentials were not available. |

Bootstrap Super Admin is closed on the live project. `platform/meta` exists, and Sign in does not offer First-time Super Admin setup.

The internal `/design-system` gallery is omitted on purpose. It is not a role screen.

Captured files are in `docs/screenshots/`. The checklist records which screens are still missing.

## 3. Use cases, framework, and test cases

The three actors match in the use case list, the PlantUML source, the framework, and the test tables: Musician (Customer), Admin (Studio Owner), and Super Admin.

The PlantUML source now includes the use cases named in the list, including filter, map, recently viewed, Near me, favorites, rebook, bulk review, request handling, completion, review reply, PDF export, provision, ban or suspend, and audit log.

The framework inputs and processes name recently viewed, Near me, favorites, rebook, and bulk approval.

Test tables keep Actual Result and Pass/Fail blank. NF-001 keeps 3 seconds as a target, not a measured result.

Features still without a dedicated test case: peak or block pricing, review submit, dispute open, delete account, theme, and language. Those features are described in the chapters.

## 4. Terminology

| Term | Required form | Finding |
|---|---|---|
| Musician role | Musician (Customer) | Used in headings, actors, and test section titles. |
| Owner role | Admin (Studio Owner) | Used in headings, actors, and test section titles. |
| Platform role | Super Admin | Used throughout. |
| Booking statuses | Requested, Awaiting payment, Pending, Rejected, Confirmed, Completed, Cancelled, Declined, Expired, No-show | Chapter 1 and Chapter 2 use these labels. |
| Owner tabs | Today, Calendar, Bookings, Studio | Match the app. |
| Super Admin tabs | Home, Studios, Users, Moderate, Settings | Manual uses Moderate. The Moderation screen title is named separately. |
| Musician home after login | Browse | Wireframe, manual, WB-MUS001, BB-MUS001, and WB-SUP002 use Browse. |

Payment wording is consistent: proof is submitted, status becomes Pending, owner approval sets Confirmed.

## 5. Promises the original paper made that the app does not deliver

These items were removed or rewritten in the revised chapters. They remain listed so the original claims are not pasted back into the Word file.

| Original promise | What the app does |
|---|---|
| Payment success confirms the booking and stores a receipt | Proof submission sets Pending. Owner verification sets Confirmed. The proof image can be viewed. There is no receipt PDF. |
| A declined payment releases the time and saves no confirmed booking | Owner rejection sets Rejected. The musician can resubmit. The slot is released by expiry, cancel, or decline. |
| Firebase Storage stores studio images | Uploads go to Cloudinary. `firebase_storage` is not in `pubspec.yaml`. |
| Lottie animations | Lottie is not in the project. |
| GridView studio results | Browse uses a paged list and an optional map. |
| Owner home lists Studio Profile, Rooms, Schedule, Bookings, and Reports | Owner tabs are Today, Calendar, Bookings, and Studio. |
| Owner Reports with a free start and end date | Owner analytics are Insights for 7, 30, or 90 days, with PDF export. |
| Super Admin city list controls musician search | Browse cities come from approved studio records. Owner city is free text. |
| Card or in-app wallet checkout | Payment methods are GCash and Maya proof, plus walk-in cash. |
| Refund paid back to the musician | The app stores `refundAmount` only. |
| Studio GCash or Maya account number on the payment screen | The studio model has no payment-account field. Musician studio detail and the payment screen do not show an account number. |
| iOS as a finished submitted target | The repository contains an `ios/` folder, and Firebase has a registered iOS app. An installed or submitted iOS build is **[VERIFY]**. |

## 6. Live checks completed on December 20, 2026

- Cloud Functions on `bandar-studio-finder`: none deployed.
- Firestore rules: live release matched the repository `firestore.rules` file.
- Push delivery through `sendPushOnNotification`: not live, because that function is not deployed.
- Bootstrap Super Admin: closed. `platform/meta` exists with `bootstrapComplete`.
- Current live owner account: email-verified.
- Studio payment account: no GCash or Maya account field, and the musician screens do not show one.
- Package publishers and documentation page titles used in Chapter 2 references were checked on pub.dev and the Flutter and Firebase docs.

## 7. Items still marked for checking

- Email verification for a newly provisioned owner: **[VERIFY]**
- iOS installed or submitted build: **[VERIFY]**
- Gantt end days inside each week column: **[VERIFY]**
- Remaining screens in `docs/screenshot_checklist.md`. Do not invent images.
- Test Actual Result and Pass/Fail cells stay blank.

# BandAr: Development of a Mobile-Based Band Studio Booking Platform

**Chapter 2 (revised)**

Source of truth: the Flutter and Firebase code in this repository, checked against `docs/app_inventory.md`, `docs/paper_gap_report.md`, and `docs/Chapter1_revised.md`. Screenshot slots are listed in `docs/screenshot_checklist.md`. Captured images are stored in `docs/screenshots/`. Unverifiable claims are marked **[VERIFY]**. Assumptions are marked **[ASSUMPTION]**. Test Actual Result and Pass/Fail cells are left blank.

---

## VI. Wireframe/Prototype

Each wireframe is one screen. The note sits on the left and the phone sits on the right, lined up the same way on every page. Capture each screen from the running application using `docs/screenshot_checklist.md`.

### Shared screens

Loading Page:  
This screen appears when the application is opened. It waits for sign-in and onboarding, then routes onward.

Onboarding Page:  
This screen appears on first launch, before sign-in, when onboarding is not yet complete. It has three intro pages.

Login Page:  
Super Admin, Admin (Studio Owner), and Musician (Customer) all sign in on this screen. The screen also opens Create account, Forgot password, and first Super Admin setup when that setup is still open.

Register Page:  
A musician creates a customer account here. A studio owner does not register on this screen. The Super Admin issues that account.

Forgot Password Page:  
The user enters an email address so the application can send a password-reset message.

Verify Email Page:  
This screen appears after sign-in while Firebase Auth reports the email as unverified. The role home opens after verification.

Bootstrap Super Admin Page:  
This screen creates the first Super Admin account. It is available only while `platform/meta` does not exist. On the live project, `platform/meta` exists and `bootstrapComplete` is true. The Sign in screen does not show First-time Super Admin setup, and opening `/bootstrap-super-admin` returns to Sign in.

### Musician (Customer)

Home Page (Musician):  
After login and email verification, Browse is the home screen. The bottom tabs are Browse, Bookings, and Profile.

Browse Studios:  
The musician searches approved studios by keyword, city, and optional filters, including Near me and favorites. Results appear as a list, and the map can be turned on. Recently viewed studios appear when the search is empty. Date and start hour are optional.

Studio Page:  
The studio page shows photos, address, booking mode, rating, rooms, hourly rate, house rules, cancellation policy, equipment, live availability, and reviews. The musician starts a booking from a room.

Book a Session:  
The musician moves through Room, Time, Extras, and Review. The total includes the room charge, add-on fees, and the platform fee.

Payment Page:  
The musician chooses GCash or Maya, enters a reference number, and uploads a screenshot. The booking stays unconfirmed until the studio owner approves the proof.

Booking Confirmation:  
This screen shows Request sent, Hold created, or Payment submitted, according to the booking status.

My Bookings:  
Upcoming and past sessions are listed with the studio, the room, the time, and the status. The musician can open one to continue payment, move it, cancel it, or rebook when the status allows.

Empty Bookings:  
This message is shown when the musician has no sessions in the selected tab.

Booking Detail:  
The musician reads the status, payment, and split share, and can add the session to a calendar, share it, pay, reschedule, cancel, review, or open a dispute.

Profile:  
The musician sees the account name and photo, and can open settings or notifications.

Edit Profile:  
The musician updates the profile, including the photo.

Settings:  
The musician sets appearance, language, and notification switches, then signs out or deletes the account.

Notifications:  
The musician reads booking, payment, reminder, and review-reply notices.

### Admin (Studio Owner)

Today (Studio Owner):  
The studio owner sees the greeting, setup card, items that need attention, today’s sessions, and summary cards for this studio only. Walk-in starts from this screen.

Insights (Studio Owner):  
The owner reads bookings, revenue, pending count, booking trend, and peak hours for 7, 30, or 90 days, and can export a PDF.

Calendar (Studio Owner):  
The owner reads the day or week grid, switches rooms, and can add a walk-in or a blocked period.

Bookings (Studio Owner):  
Pending, Confirmed, Cancelled, and All list only this studio’s bookings. The Confirmed list includes Confirmed and Completed sessions. The owner accepts or declines a request, approves or rejects payment proof, cancels with a reason, marks Completed or No-show, and records a walk-in. Pending can approve or reject a selected group of Requested or Pending bookings.

Studio Hub (Studio Owner):  
The owner sees studio status and setup progress, then opens Profile, Location, Photos, Rooms, Opening hours, Blocked dates, Policies, Booking mode, and Reviews.

Studio Profile (Studio Owner):  
The owner saves the studio name, address, city, contact, description, and house rules. A new studio stays pending until the Super Admin approves it.

Location (Studio Owner):  
The owner pins the studio on the map.

Photos (Studio Owner):  
The owner uploads, reorders, and removes studio photos. The first photo is the cover.

Rooms and Rates (Studio Owner):  
The owner adds each room with a capacity and an hourly rate, and can attach an equipment add-on, a block-hour rate, and peak pricing.

Opening Hours (Studio Owner):  
The owner sets the open and close time for each day, or marks the day closed.

Blocked Dates (Studio Owner):  
The owner blocks a room period that must stay closed, such as maintenance.

Policies (Studio Owner):  
The owner saves the cancellation policy, notice hours, and refund percent.

Booking Mode (Studio Owner):  
The owner chooses Instant or Request.

Reviews (Studio Owner):  
The owner reads musician reviews and can reply.

Walk-in Cash (Studio Owner):  
The owner records a cash session for a named walk-in guest. The booking is stored as Confirmed.

Settings (Studio Owner):  
The owner uses the same account settings as the other roles.

Notifications (Studio Owner):  
The owner opens the same notification list from the bell on Today, Bookings, or the Studio hub.

### Super Admin

Home (Super Admin):  
The Super Admin sees platform counts and pending studio actions.

Studios (Super Admin):  
The Super Admin approves a pending studio so musicians can find it, rejects it with a reason, or suspends it so new bookings stop. A suspended studio can be reactivated.

Users (Super Admin):  
The Super Admin issues an Admin (Studio Owner) account or another Super Admin account, and can suspend, ban, or reactivate a user.

Moderation (Super Admin):  
The tab label is Moderate. The screen title is Moderation. The Super Admin reviews disputes, reported reviews, and the audit log.

Platform Settings (Super Admin):  
The Super Admin sets the platform fee and a city list. Musician browse cities come from approved studio records.

Platform Reports (Super Admin):  
The Super Admin reads approved studios, active musicians, confirmed and completed bookings, amount paid, and platform fee across studios, then can export a PDF.

Notifications (Super Admin):  
The Super Admin opens the notification list from the bell on Home.

## VII. User Interface Manual

This section describes how a person moves through BandAr. The musician searches, books, and submits payment proof. The studio owner runs one studio. The Super Admin approves studios, manages accounts, and reads the platform. The screens below follow that order.

### Step 1: Login and Account Access

When the application opens, a short loading screen is shown. On first launch, onboarding appears before sign-in. A musician signs in with email and password, or opens Create account and registers with a name, email, mobile number, and password of at least 8 characters. The studio owner and the Super Admin also sign in on this screen. Their accounts are issued by the Super Admin, so they do not use the musician registration form. Forgot password sends a reset email. After sign-in, an unverified email opens the verify-email screen. A suspended, banned, or closed account is refused. After a successful verified sign-in, BandAr opens the home screen that matches the role.

### Step 2: Home Page

Browse is the musician home, with Bookings and Profile in the bottom tabs. The studio owner home is Today, with Calendar, Bookings, and Studio in the bottom tabs or side rail. Insights and Settings open from Today. The Super Admin home is Platform overview, with Studios, Users, Moderate, and Settings in the tabs. Platform Reports opens from the Super Admin reports route. Each person starts from the work that role is allowed to do.

### Step 3: Browsing Studios

The musician may enter a search term, a city, and optional filters for date, start hour, maximum hourly rate, minimum rating, equipment, distance, Near me, and favorites. Recently viewed studios appear when the search is empty. Sort options are lowest price, highest rating, and nearest. BandAr lists approved studios. A studio that is still pending, rejected, or suspended does not appear in this list. Opening a studio shows photos, rooms, rates, equipment add-ons, house rules, cancellation policy, live availability, and reviews. When a date filter is off, the list is not limited to studios that have a free room for one chosen period.

### Step 4: Booking a Session

On the studio page the musician selects a room and starts booking. The stepper asks for the room, the date and start time, the number of hours, add-ons, optional bandmate names, and a split count. Session length is 1 to 12 hours. BandAr checks the open hours, blocked periods, and other bookings. When the block is free, Review shows the room charge, the add-on fees, the platform fee, and the total. The split count only shows a share. The musician still pays the studio the full total.

If the studio uses Instant mode, confirming the review creates an Awaiting payment hold for 15 minutes and opens Payment. If the studio uses Request mode, confirming the review creates a Requested hold for 24 hours and opens the confirmation screen. Payment starts only after the owner accepts the request.

### Step 5: Paying for the Booking

The payment screen shows the same total. The musician chooses GCash or Maya, enters a reference number of at least four characters, and uploads a screenshot. Submitting the proof stores the payment record and sets the booking to Pending. The confirmation screen says Payment submitted. The studio owner then approves or rejects the proof. Approval sets the booking to Confirmed. Rejection sets the booking to Rejected and lets the musician submit a corrected proof. An unpaid hold expires after 15 minutes and releases the time. The application stores the proof image. It does not create a payment receipt PDF.

The studio record stores a contact number and has no GCash or Maya account-number field. Musician studio detail and the payment screen do not display a payment account. The musician still chooses GCash or Maya and submits a reference and screenshot.

### Step 6: Managing a Booking

Under My Bookings the musician sees upcoming and past sessions, with the studio, the room, the time, the status, and the total. Status labels are Requested, Awaiting payment, Pending, Rejected, Confirmed, Completed, Cancelled, Declined, Expired, and No-show. A Requested, Awaiting payment, or Rejected booking can be cancelled, and the stored refund amount is zero. A Confirmed booking can be moved to a new free time before the start, or cancelled with a reason before the start. If the cancellation is at least the studio notice hours before start, the stored refund amount is the total times the refund percent. Otherwise the stored refund amount is zero. The application stores the refund amount. It does not send the money back. After Completed, Cancelled, Declined, Expired, or No-show, the musician can rebook the room.

### Step 7: Studio Owner and Super Admin

The studio owner opens Today to see the day’s sessions and to record a walk-in cash booking. Calendar shows the day and week grid. Bookings lists only that studio’s sessions. The owner accepts a request, which opens a new 15-minute payment hold, or declines it with a reason. The owner approves payment proof to confirm the booking, or rejects it with a reason. Pending can also approve or reject a selected group. After a confirmed session has started, the owner marks it Completed or No-show. Studio hub opens Profile, Location, Photos, Rooms and pricing, Opening hours, Blocked dates, Policies, Booking mode, and Reviews. A blocked period that overlaps an upcoming booking is refused. Insights shows 7, 30, or 90 day totals and exports `bandar-insights-{days}.pdf`.

The Super Admin opens Studios to approve, reject, suspend, or reactivate a studio. Users issues an Admin (Studio Owner) or Super Admin account and can suspend, ban, or reactivate a person. Moderate handles disputes and reported reviews. Platform Settings saves the fee and the city list. Platform Reports reads totals for a date range and exports `bandar-platform-{date}.pdf`. A reversed date range is refused.

## VIII. Use Case Diagram

The use case diagram has three actors only: Super Admin, Admin (Studio Owner), and Musician (Customer). A line runs from an actor to each use case that actor performs. Log In, Verify Email, Manage Profile, and Manage Settings are shared. Book a Session includes Check Availability. Instant booking then extends to Submit Payment Proof. Request booking extends to Wait for Owner Decision. Confirm Booking includes Verify Payment Proof, except when the owner records a walk-in cash session.

The original figure listed Pay for a Booking as a separate musician use case, and the original prose said Book a Session includes Pay for a Booking so that the booking is confirmed only after the musician pays. In the built application, submitting proof does not confirm the booking.

### Musician (Customer)

- Register Account
- Log In
- Verify Email
- Reset Password
- Manage Profile
- Manage Settings
- Delete Account
- Browse Studios
- Filter and Sort Studios
- View Studio on Map
- View Recently Viewed
- Use Near Me
- Save Favorite
- Book a Session
- Submit Payment Proof
- Manage Own Bookings
- Rebook Session
- Reschedule Booking
- Cancel Booking
- Review Session
- Report Review
- Open Dispute
- View Notifications

### Admin (Studio Owner)

- Log In
- Verify Email
- Manage Profile
- Manage Settings
- Set up Studio
- Manage Rooms and Rates
- Manage Studio Schedule
- Manage Blocked Dates
- Set Booking Mode
- Manage Studio Bookings
- Accept or Decline Request
- Verify Payment Proof
- Bulk Approve or Reject
- Record Walk-in Booking
- Mark Completed or No-show
- Reply to Review
- View Insights
- Export Studio PDF
- View Notifications

### Super Admin

- Log In
- Verify Email
- Manage Profile
- Manage Settings
- Manage Studio Accounts
- Manage User Accounts
- Provision Privileged Account
- Configure the Platform
- Moderate Disputes and Reviews
- View Audit Log
- View Platform Reports
- Export Platform PDF

### Include and extend relationships

- Book a Session `<<include>>` Check Availability
- Book a Session `<<extend>>` Submit Payment Proof, for Instant mode after the hold is created, and for Request mode after the owner accepts
- Book a Session `<<extend>>` Wait for Owner Decision, for Request mode
- Submit Payment Proof `<<include>>` Upload Payment Screenshot
- Manage Studio Bookings `<<include>>` Verify Payment Proof, when a Pending payment is approved or rejected
- Manage Studio Bookings `<<extend>>` Record Walk-in Booking
- Cancel Booking `<<include>>` Compute Stored Refund Amount, when a musician cancels a Confirmed booking
- Manage Studio Accounts `<<include>>` Approve, Reject, Suspend, or Reactivate Studio

```plantuml
@startuml
left to right direction
actor "Musician (Customer)" as Musician
actor "Admin (Studio Owner)" as Owner
actor "Super Admin" as Super

rectangle BandAr {
  usecase "Register Account" as UC_Register
  usecase "Log In" as UC_Login
  usecase "Verify Email" as UC_Verify
  usecase "Reset Password" as UC_Reset
  usecase "Manage Profile" as UC_Profile
  usecase "Manage Settings" as UC_Settings
  usecase "Delete Account" as UC_Delete
  usecase "Browse Studios" as UC_Browse
  usecase "Filter and Sort Studios" as UC_Filter
  usecase "View Studio on Map" as UC_Map
  usecase "View Recently Viewed" as UC_Recent
  usecase "Use Near Me" as UC_Near
  usecase "Save Favorite" as UC_Fav
  usecase "Book a Session" as UC_Book
  usecase "Check Availability" as UC_Avail
  usecase "Submit Payment Proof" as UC_Proof
  usecase "Upload Payment Screenshot" as UC_Shot
  usecase "Wait for Owner Decision" as UC_Wait
  usecase "Manage Own Bookings" as UC_MyBook
  usecase "Rebook Session" as UC_Rebook
  usecase "Report Review" as UC_Report
  usecase "Open Dispute" as UC_Dispute
  usecase "View Notifications" as UC_Notes
  usecase "Cancel Booking" as UC_Cancel
  usecase "Compute Stored Refund Amount" as UC_Refund
  usecase "Reschedule Booking" as UC_Move
  usecase "Review Session" as UC_Review
  usecase "Set up Studio" as UC_Setup
  usecase "Manage Rooms and Rates" as UC_Rooms
  usecase "Manage Studio Schedule" as UC_Sched
  usecase "Manage Blocked Dates" as UC_Blocks
  usecase "Set Booking Mode" as UC_Mode
  usecase "Manage Studio Bookings" as UC_OwnerBook
  usecase "Verify Payment Proof" as UC_VerifyPay
  usecase "Bulk Approve or Reject" as UC_Bulk
  usecase "Accept or Decline Request" as UC_Request
  usecase "Mark Completed or No-show" as UC_Close
  usecase "Reply to Review" as UC_Reply
  usecase "Record Walk-in Booking" as UC_Walk
  usecase "View Insights" as UC_Insights
  usecase "Export Studio PDF" as UC_OwnerPdf
  usecase "Manage Studio Accounts" as UC_Studios
  usecase "Manage User Accounts" as UC_Users
  usecase "Provision Privileged Account" as UC_Provision
  usecase "Configure the Platform" as UC_Config
  usecase "Moderate Disputes and Reviews" as UC_Mod
  usecase "Ban or Suspend User" as UC_Ban
  usecase "View Audit Log" as UC_Audit
  usecase "View Platform Reports" as UC_PlatRep
  usecase "Export Platform PDF" as UC_PlatPdf
}

Musician --> UC_Register
Musician --> UC_Login
Musician --> UC_Verify
Musician --> UC_Reset
Musician --> UC_Profile
Musician --> UC_Settings
Musician --> UC_Delete
Musician --> UC_Browse
Musician --> UC_Filter
Musician --> UC_Map
Musician --> UC_Recent
Musician --> UC_Near
Musician --> UC_Fav
Musician --> UC_Book
Musician --> UC_Proof
Musician --> UC_MyBook
Musician --> UC_Rebook
Musician --> UC_Report
Musician --> UC_Dispute
Musician --> UC_Notes
Musician --> UC_Cancel
Musician --> UC_Move
Musician --> UC_Review

Owner --> UC_Login
Owner --> UC_Verify
Owner --> UC_Profile
Owner --> UC_Settings
Owner --> UC_Setup
Owner --> UC_Rooms
Owner --> UC_Sched
Owner --> UC_Blocks
Owner --> UC_Mode
Owner --> UC_OwnerBook
Owner --> UC_VerifyPay
Owner --> UC_Bulk
Owner --> UC_Request
Owner --> UC_Close
Owner --> UC_Reply
Owner --> UC_Walk
Owner --> UC_Insights
Owner --> UC_OwnerPdf
Owner --> UC_Notes

Super --> UC_Login
Super --> UC_Verify
Super --> UC_Profile
Super --> UC_Settings
Super --> UC_Studios
Super --> UC_Users
Super --> UC_Provision
Super --> UC_Config
Super --> UC_Mod
Super --> UC_Ban
Super --> UC_Audit
Super --> UC_PlatRep
Super --> UC_PlatPdf
Super --> UC_Notes

UC_Book ..> UC_Avail : <<include>>
UC_Book ..> UC_Proof : <<extend>>
UC_Book ..> UC_Wait : <<extend>>
UC_Proof ..> UC_Shot : <<include>>
UC_OwnerBook ..> UC_VerifyPay : <<include>>
UC_OwnerBook ..> UC_Walk : <<extend>>
UC_Cancel ..> UC_Refund : <<include>>
@enduml
```

## IX. Conceptual Framework

The conceptual framework follows an Input–Process–Output model. Each role supplies inputs. BandAr processes those inputs with Flutter, Firebase Authentication, Cloud Firestore, Cloud Functions, and Cloudinary. The outputs are the records and screens that the role can read afterward.

The original figure named Firebase Storage among the processes. The built application uploads images to Cloudinary.

### Musician (Customer) inputs

- Account details and profile updates
- Studio search, filters, Near me, favorites, recently viewed, and optional date
- Session date, time, hours, add-ons, and split count
- GCash or Maya reference number and screenshot
- Cancellation, reschedule, review, and dispute details

### Admin (Studio Owner) inputs

- Account and studio profile details
- Photos and map location
- Room details, rates, add-ons, peak pricing, and block rates
- Opening hours, blocked periods, policies, and booking mode
- Request, payment, bulk approval, walk-in, completion, and no-show decisions
- Insights range and PDF export request

### Super Admin inputs

- Studio and user decisions
- Platform fee and city list
- Dispute and review-moderation notes
- Report date range and PDF export request

### Processes

Shared processes: register or sign in, verify email, manage profile, and apply role checks.

Musician processes: browse studios, book a session, submit payment proof, manage own bookings, and rebook.

Admin processes: set up the studio, manage rooms and rates, manage the schedule, manage studio bookings, verify payment proof, record a walk-in, and view Insights.

Super Admin processes: manage studio accounts, manage user accounts, configure the platform, moderate disputes and reviews, and view platform reports.

### Outputs

Musician outputs: booking status updates, payment-proof status, stored refund amount, and booking history.

Admin outputs: updated studio and rates, updated schedule, booking records, and Insights PDF.

Super Admin outputs: updated accounts, updated studio status, updated platform settings, and platform reports PDF.

```mermaid
flowchart LR
  subgraph Inputs
    MI["Musician inputs: account, search, booking, payment proof"]
    OI["Owner inputs: studio, rooms, hours, booking decisions"]
    SI["Super Admin inputs: studio, user, fee, report range"]
  end

  subgraph Processes
    P["Flutter, Firebase Auth, Cloud Firestore, Cloud Functions, Cloudinary"]
    MP["Musician: browse, book, submit proof, manage bookings"]
    OP["Owner: studio setup, schedule, verify payment, walk-in, Insights"]
    SP["Super Admin: studios, users, settings, moderation, reports"]
  end

  subgraph Outputs
    MO["Musician outputs: booking status, proof status, history"]
    OO["Owner outputs: studio, schedule, bookings, Insights PDF"]
    SO["Super Admin outputs: accounts, settings, platform PDF"]
  end

  MI --> P --> MP --> MO
  OI --> P --> OP --> OO
  SI --> P --> SP --> SO
```

## X. Gantt Chart

The schedule runs from October 5, 2026 through December 14, 2026. Planning and the interface come first. Flutter setup overlaps the end of the design work. Studio browsing, payment proof, the studio owner screens, and the Super Admin screens follow, with testing and the written documentation closing the last weeks.

The original figure used week columns. The day ranges below follow those bars. Exact end days inside a week are **[VERIFY]**. Task names that no longer match the built work are renamed: Payment and Receipts becomes Payment Proof and Verification; Studio Owner Dashboard becomes Studio Owner Today, Calendar, and Studio; Super Admin and Reports becomes Super Admin, Moderation, and Reports.

| Task Name | Start | End |
|---|---|---|
| Planning and Requirements | October 5, 2026 | October 15, 2026 |
| UI Design and Prototyping | October 12, 2026 | October 29, 2026 |
| Flutter Setup and Authentication | October 19, 2026 | November 5, 2026 |
| Studio Browsing and Booking | November 2, 2026 | November 19, 2026 |
| Payment Proof and Verification | November 16, 2026 | November 26, 2026 |
| Studio Owner Today, Calendar, and Studio | November 16, 2026 | December 3, 2026 |
| Super Admin, Moderation, and Reports | November 23, 2026 | December 3, 2026 |
| Testing and Debugging | November 30, 2026 | December 14, 2026 |
| Documentation and Finalization | December 7, 2026 | December 14, 2026 |

```mermaid
gantt
    title BandAr schedule
    dateFormat YYYY-MM-DD
    axisFormat %b %d
    section Planning
    Planning and Requirements :a1, 2026-10-05, 2026-10-15
    UI Design and Prototyping :a2, 2026-10-12, 2026-10-29
    section Build
    Flutter Setup and Authentication :a3, 2026-10-19, 2026-11-05
    Studio Browsing and Booking :a4, 2026-11-02, 2026-11-19
    Payment Proof and Verification :a5, 2026-11-16, 2026-11-26
    Studio Owner Today, Calendar, and Studio :a6, 2026-11-16, 2026-12-03
    Super Admin, Moderation, and Reports :a7, 2026-11-23, 2026-12-03
    section Close
    Testing and Debugging :a8, 2026-11-30, 2026-12-14
    Documentation and Finalization :a9, 2026-12-07, 2026-12-14
```

## XI. Test Case

The tables follow the three actors. White-box cases look at the checks inside login, booking, payment proof, the schedule, and studio approval. Black-box cases look at the same work from the screen. Functional cases walk through a complete booking. Non-functional cases cover speed, the password, and the phone layout. The Actual Result and Pass/Fail columns stay blank until the application is tested.

### Musician (Customer) White-Box Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| WB-MUS001 | Login Validation | Verify that sign-in checks the email, the password, the role, the account status, and email verification before opening Browse. | A Musician account exists and is active. Firebase Authentication is reachable. The login screen is open. | 1. Enter the musician email and the correct password. 2. Submit the form. 3. Complete email verification if the verify screen opens. 4. Repeat with a wrong password. 5. Repeat with a suspended musician account. | The active verified musician is signed in and Browse opens. A wrong password does not create a session. A suspended account is refused. An unverified email opens Verify email. | | |
| WB-MUS002 | Booking Save | Verify that a booking is stored only when the whole time block is inside open hours and does not overlap another booking. | The musician is signed in. The studio is approved, uses Instant mode, and has one room with open hours. One upcoming booking already occupies 2:00 p.m. to 4:00 p.m. | 1. Choose that room for 2:00 p.m. to 4:00 p.m. 2. Submit the booking. 3. Choose the same room for 4:00 p.m. to 6:00 p.m. 4. Submit the booking. 5. Read the booking records for that room and date. | The overlapping block is refused and no second record is written for 2:00 p.m. The 4:00 p.m. block is stored as Awaiting payment with the musician id, the room id, and the hours. | | |
| WB-MUS003 | Payment Proof Record | Verify that submitted GCash or Maya proof sets Pending, and that owner approval confirms the booking. | The musician has an Awaiting payment booking on the payment screen. The hold has not expired. | 1. Choose GCash or Maya. 2. Enter a reference of at least four characters and upload a screenshot. 3. Submit the proof. 4. Read the booking status and the payment record. 5. As the owner, approve the proof. 6. Read the booking status again. | After submit, the booking is Pending and the reference and proof URL are stored. After owner approval, the booking is Confirmed. The slot stays held while the booking is Pending. | | |
| WB-MUS004 | Request Hold | Verify that Request mode stores Requested and does not open payment until the owner accepts. | The musician is signed in. The approved studio uses Request mode. The chosen hours are free. | 1. Complete the booking review. 2. Send the request. 3. Read the booking status. 4. As the owner, accept the request. 5. Read the status again. | The first status is Requested. After acceptance, the status is Awaiting payment and a 15-minute hold starts. | | |
| WB-MUS005 | Refund Amount | Verify that a musician cancel of a Confirmed booking stores the refund from notice hours and refund percent. | The musician has a Confirmed booking. The studio notice hours and refund percent are saved. | 1. Cancel the booking with enough notice. 2. Read `refundAmount`. 3. Repeat with a second Confirmed booking cancelled inside the notice window. | The first cancel stores total times refund percent. The second cancel stores 0. The application does not send money. | | |

### Admin (Studio Owner) White-Box Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| WB-ADM001 | Schedule Block | Verify that a blocked period is saved only when it does not cover an upcoming booking, and that a saved block cannot be booked. | The studio owner is signed in. A room exists. An upcoming booking occupies 1:00 p.m. to 3:00 p.m. on a chosen date. | 1. Open Blocked dates or Calendar for that room. 2. Add a block from 1:00 p.m. to 3:00 p.m. and save. 3. Add a block from 5:00 p.m. to 7:00 p.m. and save. 4. As a musician, open that room at 5:00 p.m. | The 1:00 p.m. block is refused. The conflict message names the musician and the room. The 5:00 p.m. block is stored. The musician cannot book 5:00 p.m. on that room. | | |
| WB-ADM002 | Room Rate Save | Verify that a room is stored with its hourly rate and that a blank or zero rate is rejected. | The studio owner is signed in. The studio profile exists. | 1. Open Rooms and add a room with a name, a capacity, and an hourly rate. 2. Save. 3. Add a second room with the rate left at zero. 4. Save. 5. Read the room records. | The first room is stored with the name, the capacity, and the rate. The zero-rate room is not stored. | | |
| WB-ADM003 | Payment Approval | Verify that only the owner can move a Pending payment to Confirmed. | A booking is Pending with a stored proof. The owner is signed in. | 1. Approve the payment. 2. Read the booking and payment records. 3. On another Pending booking, reject the proof with a reason. | Approval sets Confirmed and verified. Rejection sets Rejected and stores the reason. | | |
| WB-ADM004 | Walk-in Save | Verify that a walk-in is stored as Confirmed cash with platform fee 0. | The owner is signed in. An active room is free for the chosen hours. | 1. Open Walk-in. 2. Enter a musician name, room, date, start, and hours. 3. Save. 4. Read the booking and payment records. | The booking is Confirmed, `musicianId` is `walk-in`, the payment is verified cash, and the platform fee is 0. | | |

### Super Admin White-Box Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| WB-SUP001 | Studio Approval | Verify that approving a studio makes it searchable and that suspending it removes it from new searches. | The Super Admin is signed in. A studio is Pending and has at least one room. | 1. Open the studio and choose Approve. 2. Search for that city as a musician. 3. Suspend the studio and enter a reason. 4. Search again. | The studio status becomes Approved and the musician search lists it. After suspension the status is Suspended and the new search skips it. | | |
| WB-SUP002 | Account Suspend | Verify that a suspended account cannot start a session and that reactivating it allows login. | The Super Admin is signed in. An active musician account exists. | 1. Open the musician and choose Suspend. 2. Enter a reason. 3. Attempt to log in as that musician. 4. Reactivate the account. 5. Log in again. | The suspended login is refused. After reactivation, Browse opens. | | |

### Musician (Customer) Black-Box Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| BB-MUS001 | Musician Login | Verify that a musician can log in with a valid account. | A Musician account exists and the email is verified. The login screen is reachable. | 1. Open the login screen. 2. Enter the email and password. 3. Tap Sign in. 4. Observe the next screen. | Browse opens. A session is created. A wrong password shows an error and does not open Browse. | | |
| BB-MUS002 | Browse Studios | Verify that a musician can see approved studios and the studio details. | The musician is signed in. At least one studio is approved. | 1. Open Browse. 2. Enter a city, and optionally a date and start hour. 3. Open a studio from the list. | Matching studios show the name, the city, and a rate. The studio page shows photos, rooms, rates, house rules, cancellation policy, and live availability. | | |
| BB-MUS003 | Book a Session | Verify that a musician can reserve a free room in Instant mode. | The musician is signed in. The studio uses Instant mode. A room is free for the chosen hours. | 1. Open a studio. 2. Choose a room, a date, a start time, and a number of hours. 3. Confirm the booking. | The total is shown before confirmation. The flow continues to payment. A time that is already taken is refused. | | |
| BB-MUS004 | Submit Payment Proof | Verify that payment proof sets Pending and that Confirmed appears after owner approval. | A booking total is on the payment screen. | 1. Review the total. 2. Submit GCash or Maya proof. 3. Open My Bookings. 4. After the owner approves, open My Bookings again. | After submit, the booking is Pending. After owner approval, My Bookings lists the session as Confirmed. The proof image can be viewed. No receipt screen opens. | | |
| BB-MUS005 | Manage Bookings | Verify that a musician can view, move, or cancel a personal booking. | The musician is signed in. The musician has an upcoming Confirmed booking. | 1. Open My Bookings. 2. Open the upcoming booking. 3. Move it to another free time. 4. Cancel a booking. | The list shows the studio, the room, the time, and the status. A move is kept only when the new time is free. A cancelled booking no longer holds the old time. | | |
| BB-MUS006 | Request to Book | Verify that Request mode sends a request before payment. | The musician is signed in. The studio uses Request mode. The hours are free. | 1. Complete the booking review. 2. Send the request. 3. Open the confirmation screen. | The screen shows Request sent. Payment does not open yet. | | |
| BB-MUS007 | Notifications | Verify that the musician can open booking notices. | The musician is signed in. At least one notification exists. | 1. Open the notification bell. 2. Read the list. 3. Mark notices read if that control is shown. | The list shows the notice text and unread or read state. | | |
| BB-MUS008 | Browse extras | Verify Near me, favorites, and recently viewed. | The musician is signed in. At least one approved studio has been opened before. Location permission can be granted. | 1. Open Browse with an empty search. 2. Read Recently viewed. 3. Turn on Near me if location is allowed. 4. Save a favorite and open favorites only. | Recently viewed shows the opened studio. Near me uses device location when allowed. Favorites only lists saved studios. | | |
| BB-MUS009 | Rebook | Verify that a finished booking can start a new booking for the same room. | The musician has a Completed, Cancelled, Declined, Expired, or No-show booking. | 1. Open My Bookings or the booking detail. 2. Tap Rebook or Rebook this room. | The book-session screen opens for the same studio and room. | | |

### Admin (Studio Owner) Black-Box Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| BB-ADM001 | Owner Login | Verify that a studio owner reaches Today. | An Admin (Studio Owner) account exists and the email is verified. The login screen is reachable. | 1. Open the login screen. 2. Enter the owner email and password. 3. Tap Sign in. | Today opens. A wrong password shows an error. | | |
| BB-ADM002 | Set Up Studio | Verify that the owner can save the studio profile and policies. | The studio owner is signed in. | 1. Open Studio Profile. 2. Enter the name, address, city, contact, description, and house rules. 3. Save. 4. Open Policies and save the cancellation text, notice hours, and refund percent. | The profile and policies are kept. A new studio stays Pending until the Super Admin approves it. A blank name or city is not saved. | | |
| BB-ADM003 | Manage Rooms | Verify that the owner can add a room and a rate. | The studio owner is signed in. The studio profile exists. | 1. Open Rooms. 2. Add a room with a name, a capacity, and an hourly rate. 3. Add an equipment add-on with a fee. 4. Save. | The room appears in the studio room list. The rate and the add-on fee are shown. | | |
| BB-ADM004 | Manage Bookings | Verify that the owner sees only this studio’s bookings and can close one. | The studio owner is signed in. The studio has an upcoming booking. | 1. Open Bookings. 2. Open a booking. 3. Cancel it and enter a reason. | The list shows the musician, the room, the time, and the status. Bookings for other studios are not listed. The cancelled booking frees the time. | | |
| BB-ADM005 | Studio Insights | Verify that the owner can read booking totals and export a PDF. | The studio owner is signed in. The studio has at least one booking in the last 7 days. | 1. Open Insights. 2. Choose 7d, 30d, or 90d. 3. Read the totals. 4. Tap Export. | Bookings, revenue, and pending count are shown for the selected range. Export builds `bandar-insights-{days}.pdf`. | | |
| BB-ADM006 | Walk-in Booking | Verify that the owner can record a cash walk-in. | The owner is signed in. A room is free. | 1. Open Walk-in from Today, Calendar, or Bookings. 2. Enter the guest name and hours. 3. Save. | The session appears as Confirmed on the owner calendar or bookings list. | | |
| BB-ADM007 | No-show | Verify that the owner can mark a started Confirmed session as No-show. | A Confirmed booking has reached its start time. | 1. Open the booking. 2. Mark No-show. | The status becomes No-show. | | |
| BB-ADM008 | Bulk payment review | Verify that Pending can approve or reject a selected group. | The owner is signed in. At least two bookings are Requested or Pending. | 1. Open Pending. 2. Select the bookings. 3. Approve the selection, or reject it with a reason. | Approved bookings move to the next status for that action. Rejected payment proofs become Rejected. | | |
| BB-ADM009 | Mark Completed | Verify that the owner can mark a started Confirmed session Completed. | A Confirmed booking has reached its start time. | 1. Open the booking. 2. Mark Completed. | The status becomes Completed. | | |

### Super Admin Black-Box Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| BB-SUP001 | Super Admin Login | Verify that a Super Admin reaches the platform console. | A Super Admin account exists and the email is verified. The login screen is reachable. | 1. Open the login screen. 2. Enter the Super Admin email and password. 3. Tap Sign in. | Platform overview opens. A wrong password shows an error. | | |
| BB-SUP002 | Manage Studios | Verify that the Super Admin can approve a studio and suspend it. | The Super Admin is signed in. A studio is Pending. | 1. Open Studios. 2. Approve the pending studio. 3. Suspend that studio and enter a reason. | The approved studio can appear in a musician search. The suspended studio does not accept a new booking. | | |
| BB-SUP003 | Manage Users | Verify that the Super Admin can issue a studio owner account. | The Super Admin is signed in. | 1. Open Users. 2. Provision an Admin (Studio Owner). 3. Enter a name, an email, a mobile number, and a temporary password of at least 8 characters. 4. Save. 5. Sign in as the new owner. | The new account is listed with the Admin (Studio Owner) role. If Firebase Auth reports the email unverified, Verify email opens before Today. The current live owner account is email-verified. A newly provisioned owner was not created during this check. **[VERIFY]** for a live provisioned account. | | |
| BB-SUP004 | Platform Reports | Verify that the platform report totals studios for the chosen dates and can export a PDF. | The Super Admin is signed in. At least two studios have confirmed bookings. | 1. Open Platform Reports. 2. Choose a start date and an end date. 3. Read the totals and the list by studio. 4. Export. 5. Choose an end date before the start date. | The report shows approved studios, active musicians, confirmed bookings, the amount paid, and the platform fee. Each studio in the range has its own line. Export builds a PDF. A reversed range is refused. | | |
| BB-SUP005 | Moderation | Verify that the Super Admin can open disputes and reported reviews. | The Super Admin is signed in. | 1. Open the Moderate tab. 2. Read the Moderation screen. 3. Open a dispute or a reported review if one exists. | The screen title is Moderation. The lists and audit log are visible. A resolution or hide action asks for a note when the screen requires one. | | |

### Functional Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| FN-001 | Book and Verify Payment | Verify the full path from search to a Confirmed booking. | A musician account and an approved Instant-mode studio with a free room exist. | 1. Log in as the musician. 2. Search for the studio city. 3. Book the room. 4. Submit GCash or Maya proof. 5. Open My Bookings. 6. Log in as the studio owner, open Bookings, and approve the proof. 7. Open My Bookings again as the musician. | After proof, the musician sees Pending. After owner approval, both sides see Confirmed. No receipt screen opens. | | |
| FN-002 | Cancel and Free the Slot | Verify that cancelling a booking lets another musician take that time. | A musician has a Confirmed upcoming booking. | 1. Cancel the booking. 2. Log in as a second musician. 3. Open the same room and time. 4. Book the free time. | The first booking no longer holds the time. The second musician can create a hold for that time. | | |
| FN-003 | Hidden Studio | Verify that a studio the Super Admin has not approved cannot be booked. | A studio profile is saved and still Pending. | 1. Log in as a musician. 2. Search the studio city. 3. Log in as the Super Admin and approve the studio. 4. Search again as the musician. | The pending studio is absent from the first search. The approved studio appears and can be booked. | | |
| FN-004 | Request then Pay | Verify the Request-mode path through owner acceptance and payment proof. | An approved Request-mode studio has a free room. | 1. As the musician, send a request. 2. As the owner, accept it. 3. As the musician, submit payment proof. 4. As the owner, approve the proof. | The statuses move from Requested to Awaiting payment to Pending to Confirmed. | | |
| FN-005 | Walk-in Occupies Slot | Verify that a walk-in cash booking blocks the same hours for a musician. | The owner can record a walk-in on a free room. | 1. As the owner, save a walk-in. 2. As a musician, try to book the same room and hours. | The walk-in is Confirmed. The musician booking is refused. | | |

### Non-Functional Test Cases

| Test ID | Test Case | Objective | Preconditions | Steps | Expected Result | Actual Result | Pass/Fail |
|---|---|---|---|---|---|---|---|
| NF-001 | Search Response | Verify that a studio search on a typical phone connection finishes quickly enough to use. | The musician is signed in. The catalog has approved studios. | 1. Open Browse. 2. Enter a city, and optionally a date. 3. Start the search and wait for the list. | The list appears within 3 seconds on a normal mobile connection. This 3-second value is a target, not a measured result. The screen stays responsive while the list loads. | | |
| NF-002 | Password Handling | Verify that the password is not shown again after sign-in and that a short password is refused at registration. | The register screen and the login screen are reachable. | 1. On Register, enter a password shorter than 8 characters and submit. 2. Register with a password of at least 8 characters. 3. Log out and log in. 4. Open Profile. | The short password is refused and no account is created. Profile does not display the password. | | |
| NF-003 | Phone Layout | Verify that the musician and owner screens can be used on a phone without horizontal scrolling. | The app is installed on a phone. Musician and owner accounts exist. | 1. Log in as the musician. 2. Open Browse, a studio page, the payment screen, and My Bookings. 3. Log in as the owner. 4. Open Today, Calendar, Bookings, and Studio. 5. Stay in portrait. | Text, buttons, and lists fit the screen width. The primary action on each screen is reachable without horizontal scrolling. | | |

## References

Cloudinary. (2026). *Cloudinary documentation*. https://cloudinary.com/documentation

baseflow.com. (2026). *cached_network_image* (Version 4.1.2) [Computer software]. pub.dev. https://pub.dev/packages/cached_network_image

baseflow.com. (2026). *geolocator* (Version 14.2.0) [Computer software]. pub.dev. https://pub.dev/packages/geolocator

dart.dev. (2026). *http* (Version 1.7.0) [Computer software]. pub.dev. https://pub.dev/packages/http

dart.dev. (2026). *intl* (Version 0.20.3) [Computer software]. pub.dev. https://pub.dev/packages/intl

femtopedia.de. (2026). *latlong2* (Version 0.10.1) [Computer software]. pub.dev. https://pub.dev/packages/latlong2

fluttercommunity.dev. (2026). *connectivity_plus* (Version 7.3.2) [Computer software]. pub.dev. https://pub.dev/packages/connectivity_plus

fluttercommunity.dev. (2026). *share_plus* (Version 13.3.1) [Computer software]. pub.dev. https://pub.dev/packages/share_plus

flutter.dev. (2026). *google_fonts* (Version 9.0.0) [Computer software]. pub.dev. https://pub.dev/packages/google_fonts

flutter.dev. (2026). *image_picker* (Version 1.2.4) [Computer software]. pub.dev. https://pub.dev/packages/image_picker

flutter.dev. (2026). *shared_preferences* (Version 2.5.6) [Computer software]. pub.dev. https://pub.dev/packages/shared_preferences

flutter.dev. (2026). *url_launcher* (Version 6.3.3) [Computer software]. pub.dev. https://pub.dev/packages/url_launcher

yuli.dev. (2026). *uuid* (Version 4.7.0) [Computer software]. pub.dev. https://pub.dev/packages/uuid

Fleaflet. (2026). *flutter_map* (Version 8.4.0) [Computer software]. pub.dev. https://pub.dev/packages/flutter_map

Flutter. (2026). *Flutter documentation*. https://docs.flutter.dev/

Flutter. (2026). *Widget catalog*. https://docs.flutter.dev/ui/widgets

Flutter Team. (2026). *go_router* (Version 18.2.1) [Computer software]. pub.dev. https://pub.dev/packages/go_router

Google. (2026). *Cloud Firestore*. https://firebase.google.com/docs/firestore

Google. (2026). *Cloud Functions for Firebase*. https://firebase.google.com/docs/functions

Google. (2026). *Firebase Authentication*. https://firebase.google.com/docs/auth

Google. (2026). *Firebase Cloud Messaging*. https://firebase.google.com/docs/cloud-messaging

Google. (2026). *Firebase Crashlytics*. https://firebase.google.com/docs/crashlytics

Google. (2026). *Firebase documentation*. https://firebase.google.com/docs

Google. (2026). *cloud_firestore* (Version 7.3.0 on pub.dev; project constraint ^7.2.0) [Computer software]. https://pub.dev/packages/cloud_firestore

OpenStreetMap Foundation. (n.d.). *Copyright and license*. https://www.openstreetmap.org/copyright

dash-overflow.net. (2026). *provider* (Version 6.1.6 on pub.dev; project constraint ^6.1.5+1) [Computer software]. pub.dev. https://pub.dev/packages/provider

Lottie for Flutter is omitted because the package is not in `pubspec.yaml`. Fielding’s REST dissertation is omitted because the application does not import a REST client library tied to that source. Firebase Storage documentation is omitted because image upload uses Cloudinary.

const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { setGlobalOptions } = require("firebase-functions/v2");
const admin = require("firebase-admin");
const {
  HOLD_TTL_MS,
  REQUEST_TTL_MS,
  lockIdsForRange,
  loadActiveMusician,
  loadActiveProfile,
  validateBookingWindow,
  claimLocksInTransaction,
  readLockSnaps,
  deleteOwnedLockSnaps,
  computeRefundAmount,
  computeRoomCharge,
} = require("./bookingEngine");
const {
  requireActiveSuperAdmin,
  assertNotSelfPrivilegeChange,
  assertValidAccountStatus,
  assertValidPrivilegedRole,
  assertValidStudioStatus,
} = require("./security");

admin.initializeApp();
setGlobalOptions({ region: "asia-southeast1" });

const db = admin.firestore();
const auth = admin.auth();

/**
 * Securely provisions Admin (Studio Owner) or Super Admin accounts.
 * Authorization is enforced on the backend with Admin SDK + Firestore role checks.
 * Callers can never provision/change their own account through this path.
 */
exports.provisionPrivilegedAccount = onCall(async (request) => {
  const actorUid = request.auth && request.auth.uid;
  await requireActiveSuperAdmin(db, actorUid);

  const data = request.data || {};
  const name = String(data.name || "").trim();
  const email = String(data.email || "").trim().toLowerCase();
  const mobileNumber = String(data.mobileNumber || "").trim();
  const temporaryPassword = String(data.temporaryPassword || "");
  const role = String(data.role || "").trim();

  if (!name || !email || !mobileNumber) {
    throw new HttpsError("invalid-argument", "Name, email, and mobile number are required.");
  }
  assertValidPrivilegedRole(role);
  if (temporaryPassword.length < 8) {
    throw new HttpsError(
      "invalid-argument",
      "Temporary password must be at least 8 characters."
    );
  }

  let userRecord;
  try {
    userRecord = await auth.createUser({
      email,
      password: temporaryPassword,
      displayName: name,
      disabled: false,
    });
  } catch (error) {
    const code = error && error.code;
    if (code === "auth/email-already-exists") {
      throw new HttpsError("already-exists", "An account already exists with this email.");
    }
    throw new HttpsError("internal", error.message || "Could not create Auth user.");
  }

  // Defense: never allow writing privileged profile onto the caller's own uid.
  assertNotSelfPrivilegeChange(actorUid, userRecord.uid, "role");

  const profile = {
    uid: userRecord.uid,
    name,
    email,
    mobileNumber,
    role,
    status: "active",
    createdBy: actorUid,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  try {
    await db.collection("users").doc(userRecord.uid).set(profile);
    await db.collection("auditLogs").add({
      type: "provisionPrivilegedAccount",
      actorUid,
      targetUid: userRecord.uid,
      role,
      email,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (error) {
    await auth.deleteUser(userRecord.uid);
    throw new HttpsError(
      "internal",
      "Auth user was created but profile write failed. The Auth user was rolled back."
    );
  }

  return {
    uid: userRecord.uid,
    email,
    role,
    status: "active",
  };
});

/**
 * Suspend or reactivate a user account (Auth disabled flag + Firestore status).
 * Users can never change their own account status.
 */
exports.setUserAccountStatus = onCall(async (request) => {
  const actorUid = request.auth && request.auth.uid;
  await requireActiveSuperAdmin(db, actorUid);

  const data = request.data || {};
  const targetUid = String(data.uid || "").trim();
  const status = String(data.status || "").trim();
  const reason = String(data.reason || "").trim();

  if (!targetUid) {
    throw new HttpsError("invalid-argument", "Target user id is required.");
  }
  assertValidAccountStatus(status);
  assertNotSelfPrivilegeChange(actorUid, targetUid, "account status");

  const targetSnap = await db.collection("users").doc(targetUid).get();
  if (!targetSnap.exists) {
    throw new HttpsError("not-found", "Target user profile was not found.");
  }

  // Role is immutable through this endpoint.
  const target = targetSnap.data() || {};
  if (data.role && String(data.role) !== target.role) {
    throw new HttpsError(
      "failed-precondition",
      "Account role cannot be changed through status updates."
    );
  }

  try {
    await auth.updateUser(targetUid, { disabled: status !== "active" });
  } catch (error) {
    throw new HttpsError("internal", error.message || "Could not update Auth user.");
  }

  await db.collection("users").doc(targetUid).update({
    status,
    statusReason: reason || null,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    statusChangedBy: actorUid,
  });

  await db.collection("auditLogs").add({
    type: "setUserAccountStatus",
    actorUid,
    targetUid,
    status,
    reason: reason || null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { uid: targetUid, status };
});

/**
 * Super Admin studio moderation (approve / reject / suspend / reactivate).
 * Ownership cannot be changed; only status + audit fields.
 */
exports.setStudioStatus = onCall(async (request) => {
  const actorUid = request.auth && request.auth.uid;
  await requireActiveSuperAdmin(db, actorUid);

  const data = request.data || {};
  const studioId = String(data.studioId || "").trim();
  const status = String(data.status || "").trim();
  const reason = String(data.reason || "").trim();

  if (!studioId) {
    throw new HttpsError("invalid-argument", "studioId is required.");
  }
  assertValidStudioStatus(status);
  if (
    (status === "rejected" || status === "suspended") &&
    !reason
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A reason is required for reject/suspend."
    );
  }

  const studioRef = db.collection("studios").doc(studioId);
  const studioSnap = await studioRef.get();
  if (!studioSnap.exists) {
    throw new HttpsError("not-found", "Studio was not found.");
  }

  const studio = studioSnap.data() || {};
  await studioRef.update({
    status,
    statusReason: reason || null,
    statusChangedBy: actorUid,
    statusChangedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    // Ownership is immutable through privileged moderation.
    ownerId: studio.ownerId,
  });

  await db.collection("auditLogs").add({
    type: "setStudioStatus",
    actorUid,
    studioId,
    ownerId: studio.ownerId || null,
    status,
    reason: reason || null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { studioId, status, ownerId: studio.ownerId || null };
});

/**
 * Creates a temporary booking hold with server-side validation.
 * Uses a Firestore transaction + slotLocks to prevent overlaps.
 */
exports.createBookingHold = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const musician = await loadActiveMusician(db, uid);
  const data = request.data || {};

  const studioId = String(data.studioId || "").trim();
  const roomId = String(data.roomId || "").trim();
  const hours = Number(data.hours);
  const startMs = Number(data.startAtMs);
  const selectedAddonIds = Array.isArray(data.selectedAddonIds)
    ? data.selectedAddonIds.map(String)
    : [];
  const bandmates = Array.isArray(data.bandmates)
    ? data.bandmates
        .map((name) => String(name || "").trim())
        .filter((name) => name.length > 0)
        .slice(0, 11)
    : [];
  let splitCount = Number(data.splitCount || 1);
  if (!Number.isInteger(splitCount) || splitCount < 1) splitCount = 1;
  if (splitCount > 12) splitCount = 12;

  if (!studioId || !roomId || !Number.isFinite(startMs) || !Number.isInteger(hours)) {
    throw new HttpsError(
      "invalid-argument",
      "studioId, roomId, startAtMs, and integer hours are required."
    );
  }

  const startAt = new Date(startMs);
  const validated = await validateBookingWindow({
    db,
    studioId,
    roomId,
    startAt,
    hours,
  });

  const settingsSnap = await db.collection("platform").doc("settings").get();
  const settings = settingsSnap.exists ? settingsSnap.data() || {} : {};
  const platformFeePercent = Number(settings.platformFeePercent || 0);

  const roomAddons = Array.isArray(validated.room.equipmentAddons)
    ? validated.room.equipmentAddons
    : [];
  const selectedAddons = roomAddons.filter((addon) =>
    selectedAddonIds.includes(String(addon.id))
  );
  const addonFees = selectedAddons.reduce(
    (sum, addon) => sum + Number(addon.fee || 0),
    0
  );
  const hourlyRate = Number(validated.room.hourlyRate || 0);
  const roomCharge = computeRoomCharge({
    studio: validated.studio,
    room: validated.room,
    startAt: validated.startAt,
    hours: validated.hours,
  });
  const subtotal = roomCharge + addonFees;
  const platformFee = subtotal * (platformFeePercent / 100);
  const total = subtotal + platformFee;

  const bookingRef = db.collection("bookings").doc();
  const lockIds = lockIdsForRange(
    validated.roomId,
    validated.startAt,
    validated.hours,
    validated.studio
  );
  const bookingMode =
    String(validated.studio.bookingMode || "instant") === "request"
      ? "request"
      : "instant";
  const isRequest = bookingMode === "request";
  const status = isRequest ? "requested" : "awaitingPayment";
  const holdExpiresAt = new Date(
    Date.now() + (isRequest ? REQUEST_TTL_MS : HOLD_TTL_MS)
  );

  await db.runTransaction(async (transaction) => {
    await claimLocksInTransaction({
      db,
      transaction,
      lockIds,
      bookingId: bookingRef.id,
      roomId: validated.roomId,
      studioId: validated.studioId,
      musicianId: uid,
      startAt: validated.startAt,
      endAt: validated.endAt,
      expiresAt: holdExpiresAt,
    });

    transaction.set(bookingRef, {
      musicianId: uid,
      musicianName: musician.name || "",
      studioId: validated.studioId,
      studioName: validated.studio.name || "",
      studioCity: validated.studio.city || "",
      roomId: validated.roomId,
      roomName: validated.room.name || "",
      ownerId: validated.studio.ownerId || null,
      startAt: admin.firestore.Timestamp.fromDate(validated.startAt),
      endAt: admin.firestore.Timestamp.fromDate(validated.endAt),
      hours: validated.hours,
      hourlyRate,
      roomCharge,
      addonFees,
      platformFee,
      total,
      status,
      selectedAddons,
      bandmates,
      splitCount,
      holdExpiresAt: admin.firestore.Timestamp.fromDate(holdExpiresAt),
      cancellationReason: null,
      refundAmount: 0,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  if (validated.studio.ownerId) {
    const ownerType = isRequest ? "bookingRequested" : "bookingCreated";
    const ownerNoticeId = `${bookingRef.id}_owner_${ownerType}`;
    const ownerNoticeRef = db.collection("notifications").doc(ownerNoticeId);
    const ownerExisting = await ownerNoticeRef.get();
    if (!ownerExisting.exists) {
      await ownerNoticeRef.set({
        musicianId: uid,
        ownerId: validated.studio.ownerId,
        recipientUid: validated.studio.ownerId,
        bookingId: bookingRef.id,
        paymentId: null,
        type: ownerType,
        title: isRequest ? "New booking request" : "New booking hold",
        message: isRequest
          ? `${musician.name || "A musician"} requested ${validated.room.name || "a room"} at ${validated.studio.name || "your studio"}.`
          : `${musician.name || "A musician"} held ${validated.room.name || "a room"} at ${validated.studio.name || "your studio"}.`,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }

  return {
    bookingId: bookingRef.id,
    status,
    holdExpiresAtMs: holdExpiresAt.getTime(),
    total,
  };
});

/**
 * Online payments are verified by the studio owner.
 * Clicking Pay Now must never mark a booking as paid.
 */
exports.processBookingPayment = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  await loadActiveMusician(db, uid);
  throw new HttpsError(
    "failed-precondition",
    "Submit a GCash or Maya reference number and payment screenshot. The studio must verify the payment before it can be marked paid."
  );
});

async function expireSingleHold(bookingId, booking) {
  if (booking.status !== "awaitingPayment" && booking.status !== "requested") {
    return;
  }
  const startAt = booking.startAt.toDate();
  const hours = Number(booking.hours || 1);
  const studioSnap = await db.collection("studios").doc(booking.studioId).get();
  const studio = studioSnap.exists ? studioSnap.data() || {} : {};
  const lockIds = lockIdsForRange(booking.roomId, startAt, hours, studio);
  const bookingRef = db.collection("bookings").doc(bookingId);

  await db.runTransaction(async (transaction) => {
    const latestSnap = await transaction.get(bookingRef);
    if (!latestSnap.exists) return;
    const latest = latestSnap.data() || {};
    if (latest.status !== "awaitingPayment" && latest.status !== "requested") {
      return;
    }
    const holdExpiresAt = latest.holdExpiresAt && latest.holdExpiresAt.toDate
      ? latest.holdExpiresAt.toDate().getTime()
      : 0;
    if (holdExpiresAt > Date.now()) {
      return;
    }
    const lockSnaps = await readLockSnaps({ db, transaction, lockIds });
    transaction.update(bookingRef, {
      status: "expired",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    deleteOwnedLockSnaps({
      bookingId,
      snaps: lockSnaps,
      writer: transaction,
    });
  });
}

exports.expireBookingHold = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  await loadActiveProfile(db, uid);
  const bookingId = String((request.data || {}).bookingId || "").trim();
  if (!bookingId) {
    throw new HttpsError("invalid-argument", "bookingId is required.");
  }
  const snap = await db.collection("bookings").doc(bookingId).get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = snap.data() || {};
  if (booking.musicianId !== uid && booking.ownerId !== uid) {
    await loadActiveProfile(db, uid);
  }
  if (booking.status !== "awaitingPayment" && booking.status !== "requested") {
    return { bookingId, status: booking.status };
  }
  const holdExpiresAt = booking.holdExpiresAt && booking.holdExpiresAt.toDate
    ? booking.holdExpiresAt.toDate().getTime()
    : 0;
  if (holdExpiresAt > Date.now()) {
    throw new HttpsError("failed-precondition", "This hold has not expired yet.");
  }
  await expireSingleHold(bookingId, booking);
  return { bookingId, status: "expired" };
});

exports.cancelBooking = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const profile = await loadActiveProfile(db, uid);
  const data = request.data || {};
  const bookingId = String(data.bookingId || "").trim();
  const reason = String(data.reason || "").trim();
  if (!bookingId) {
    throw new HttpsError("invalid-argument", "bookingId is required.");
  }
  if (!reason) {
    throw new HttpsError("invalid-argument", "A cancellation reason is required.");
  }

  const bookingRef = db.collection("bookings").doc(bookingId);
  const bookingSnap = await bookingRef.get();
  if (!bookingSnap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = bookingSnap.data() || {};
  const isMusicianOwner = profile.role === "musician" && booking.musicianId === uid;
  const isStudioOwner = profile.role === "admin" && booking.ownerId === uid;
  if (!isMusicianOwner && !isStudioOwner && profile.role !== "superAdmin") {
    throw new HttpsError("permission-denied", "You cannot cancel this booking.");
  }

  const musicianCancellable = [
    "awaitingPayment",
    "paymentRejected",
    "confirmed",
    "requested",
  ];
  const ownerCancellable = [
    "awaitingPayment",
    "pendingVerification",
    "paymentRejected",
    "confirmed",
    "requested",
  ];
  if (isMusicianOwner && !musicianCancellable.includes(booking.status)) {
    throw new HttpsError("failed-precondition", "This booking cannot be cancelled.");
  }
  if ((isStudioOwner || profile.role === "superAdmin") && !isMusicianOwner) {
    if (!ownerCancellable.includes(booking.status)) {
      throw new HttpsError("failed-precondition", "Only active bookings can be cancelled.");
    }
  }
  if (isMusicianOwner && booking.status === "confirmed") {
    const startAt = booking.startAt.toDate();
    if (!(startAt.getTime() > Date.now())) {
      throw new HttpsError(
        "failed-precondition",
        "Only upcoming confirmed bookings can be cancelled."
      );
    }
  }

  const studioSnap = await db.collection("studios").doc(booking.studioId).get();
  const studio = studioSnap.exists ? studioSnap.data() || {} : {};
  const refundAmount = computeRefundAmount({
    booking,
    studio,
    actorIsOwner: !isMusicianOwner,
  });

  const startAt = booking.startAt.toDate();
  const hours = Number(booking.hours || 1);
  const lockIds = lockIdsForRange(booking.roomId, startAt, hours, studio);

  await db.runTransaction(async (transaction) => {
    const latestSnap = await transaction.get(bookingRef);
    if (!latestSnap.exists) {
      throw new HttpsError("not-found", "Booking was not found.");
    }
    const latest = latestSnap.data() || {};
    if (latest.status === "cancelled") return;
    const latestMusicianCancel = [
      "awaitingPayment",
      "paymentRejected",
      "confirmed",
      "requested",
    ];
    const latestOwnerCancel = [
      "awaitingPayment",
      "pendingVerification",
      "paymentRejected",
      "confirmed",
      "requested",
    ];
    if (isMusicianOwner && !latestMusicianCancel.includes(latest.status)) {
      throw new HttpsError("failed-precondition", "This booking cannot be cancelled.");
    }
    if (!isMusicianOwner && !latestOwnerCancel.includes(latest.status)) {
      throw new HttpsError("failed-precondition", "Only active bookings can be cancelled.");
    }
    const lockSnaps = await readLockSnaps({ db, transaction, lockIds });
    transaction.update(bookingRef, {
      status: "cancelled",
      cancellationReason: reason,
      refundAmount,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    deleteOwnedLockSnaps({
      bookingId,
      snaps: lockSnaps,
      writer: transaction,
    });
  });

  if (isMusicianOwner && booking.ownerId) {
    const ownerNoticeId = `${bookingId}_owner_bookingCancelled`;
    const ownerNoticeRef = db.collection("notifications").doc(ownerNoticeId);
    const ownerExisting = await ownerNoticeRef.get();
    if (!ownerExisting.exists) {
      await ownerNoticeRef.set({
        musicianId: booking.musicianId,
        ownerId: booking.ownerId || "",
        recipientUid: booking.ownerId,
        bookingId,
        paymentId: booking.paymentId || null,
        type: "bookingCancelled",
        title: "Booking cancelled",
        message: `${booking.musicianName || "A musician"} cancelled a session at ${booking.studioName || "your studio"}. Reason: ${reason}`,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }

  if (!isMusicianOwner && booking.musicianId && booking.musicianId !== "walk-in") {
    const noticeId = `${bookingId}_bookingRejected`;
    const noticeRef = db.collection("notifications").doc(noticeId);
    const existing = await noticeRef.get();
    if (!existing.exists) {
      await noticeRef.set({
        musicianId: booking.musicianId,
        ownerId: booking.ownerId || "",
        recipientUid: booking.musicianId,
        bookingId,
        paymentId: booking.paymentId || null,
        type: "bookingRejected",
        title: "Booking rejected",
        message: `${booking.studioName || "The studio"} rejected your booking. Reason: ${reason}`,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }

  await db.collection("auditLogs").add({
    type: "cancelBooking",
    actorUid: uid,
    bookingId,
    refundAmount,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { bookingId, status: "cancelled", refundAmount };
});

exports.completeBooking = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const profile = await loadActiveProfile(db, uid);
  const bookingId = String((request.data || {}).bookingId || "").trim();
  if (!bookingId) {
    throw new HttpsError("invalid-argument", "bookingId is required.");
  }
  const bookingRef = db.collection("bookings").doc(bookingId);
  const snap = await bookingRef.get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = snap.data() || {};
  if (profile.role !== "admin" || booking.ownerId !== uid) {
    throw new HttpsError("permission-denied", "You can only complete your studio bookings.");
  }
  if (booking.status !== "confirmed") {
    throw new HttpsError("failed-precondition", "Only confirmed bookings can be marked completed.");
  }
  const startAt = booking.startAt && booking.startAt.toDate
    ? booking.startAt.toDate()
    : null;
  if (!startAt || startAt.getTime() > Date.now()) {
    throw new HttpsError(
      "failed-precondition",
      "A session can be completed only after it starts."
    );
  }

  const studioSnap = await db.collection("studios").doc(booking.studioId).get();
  const studio = studioSnap.exists ? studioSnap.data() || {} : {};
  const lockIds = lockIdsForRange(
    booking.roomId,
    booking.startAt.toDate(),
    Number(booking.hours || 1),
    studio
  );

  await db.runTransaction(async (transaction) => {
    const latestSnap = await transaction.get(bookingRef);
    if (!latestSnap.exists) {
      throw new HttpsError("not-found", "Booking was not found.");
    }
    const latest = latestSnap.data() || {};
    if (latest.ownerId !== uid) {
      throw new HttpsError("permission-denied", "You can only complete your studio bookings.");
    }
    if (latest.status !== "confirmed") {
      throw new HttpsError("failed-precondition", "Only confirmed bookings can be marked completed.");
    }
    const lockSnaps = await readLockSnaps({ db, transaction, lockIds });
    transaction.update(bookingRef, {
      status: "completed",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    deleteOwnedLockSnaps({
      bookingId,
      snaps: lockSnaps,
      writer: transaction,
    });
  });

  return { bookingId, status: "completed" };
});

exports.markBookingNoShow = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const profile = await loadActiveProfile(db, uid);
  const bookingId = String((request.data || {}).bookingId || "").trim();
  if (!bookingId) {
    throw new HttpsError("invalid-argument", "bookingId is required.");
  }
  const bookingRef = db.collection("bookings").doc(bookingId);
  const snap = await bookingRef.get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = snap.data() || {};
  if (profile.role !== "admin" || booking.ownerId !== uid) {
    throw new HttpsError("permission-denied", "You can only mark your studio bookings.");
  }
  if (booking.status !== "confirmed") {
    throw new HttpsError("failed-precondition", "Only confirmed bookings can be marked no-show.");
  }
  if (booking.startAt.toDate().getTime() > Date.now()) {
    throw new HttpsError("failed-precondition", "A session can be marked no-show after it starts.");
  }

  const studioSnap = await db.collection("studios").doc(booking.studioId).get();
  const studio = studioSnap.exists ? studioSnap.data() || {} : {};
  const lockIds = lockIdsForRange(
    booking.roomId,
    booking.startAt.toDate(),
    Number(booking.hours || 1),
    studio
  );

  await db.runTransaction(async (transaction) => {
    const latestSnap = await transaction.get(bookingRef);
    if (!latestSnap.exists) {
      throw new HttpsError("not-found", "Booking was not found.");
    }
    const latest = latestSnap.data() || {};
    if (latest.ownerId !== uid || latest.status !== "confirmed") {
      throw new HttpsError("failed-precondition", "Only confirmed bookings can be marked no-show.");
    }
    const lockSnaps = await readLockSnaps({ db, transaction, lockIds });
    transaction.update(bookingRef, {
      status: "noShow",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    deleteOwnedLockSnaps({
      bookingId,
      snaps: lockSnaps,
      writer: transaction,
    });
  });

  await writeMusicianNotice({
    bookingId,
    booking,
    type: "noShow",
    title: "Marked as no-show",
    message: `${booking.studioName || "The studio"} marked your session as a no-show.`,
  });

  return { bookingId, status: "noShow" };
});

exports.replyToStudioReview = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const profile = await loadActiveProfile(db, uid);
  const data = request.data || {};
  const reviewId = String(data.reviewId || "").trim();
  const reply = String(data.reply || "").trim();
  if (!reviewId || !reply) {
    throw new HttpsError("invalid-argument", "reviewId and reply are required.");
  }
  if (reply.length > 800) {
    throw new HttpsError("invalid-argument", "Reply is too long.");
  }
  const reviewRef = db.collection("reviews").doc(reviewId);
  const reviewSnap = await reviewRef.get();
  if (!reviewSnap.exists) {
    throw new HttpsError("not-found", "Review was not found.");
  }
  const review = reviewSnap.data() || {};
  const studioSnap = await db.collection("studios").doc(review.studioId).get();
  const studio = studioSnap.exists ? studioSnap.data() || {} : {};
  if (profile.role !== "admin" || studio.ownerId !== uid) {
    throw new HttpsError("permission-denied", "You can only reply to reviews for your studio.");
  }
  await reviewRef.update({
    ownerReply: reply,
    ownerRepliedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  if (review.musicianId) {
    const noticeId = `${reviewId}_reviewReply`;
    const noticeRef = db.collection("notifications").doc(noticeId);
    const existing = await noticeRef.get();
    if (!existing.exists) {
      await noticeRef.set({
        musicianId: review.musicianId,
        ownerId: uid,
        recipientUid: review.musicianId,
        bookingId: review.bookingId || reviewId,
        paymentId: null,
        type: "reviewReply",
        title: "Studio replied to your review",
        message: `${studio.name || "The studio"} replied: ${reply}`,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }
  return { reviewId };
});

exports.rescheduleBooking = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  await loadActiveMusician(db, uid);
  const data = request.data || {};
  const bookingId = String(data.bookingId || "").trim();
  const hours = Number(data.hours);
  const startMs = Number(data.startAtMs);
  if (!bookingId || !Number.isInteger(hours) || !Number.isFinite(startMs)) {
    throw new HttpsError(
      "invalid-argument",
      "bookingId, startAtMs, and integer hours are required."
    );
  }

  const bookingRef = db.collection("bookings").doc(bookingId);
  const bookingSnap = await bookingRef.get();
  if (!bookingSnap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = bookingSnap.data() || {};
  if (booking.musicianId !== uid) {
    throw new HttpsError("permission-denied", "You can only reschedule your own booking.");
  }
  if (booking.status !== "confirmed" || !(booking.startAt.toDate().getTime() > Date.now())) {
    throw new HttpsError(
      "failed-precondition",
      "Only upcoming confirmed bookings can be rescheduled."
    );
  }

  const startAt = new Date(startMs);
  const validated = await validateBookingWindow({
    db,
    studioId: booking.studioId,
    roomId: booking.roomId,
    startAt,
    hours,
  });

  const hourlyRate = Number(validated.room.hourlyRate || 0);
  const roomCharge = computeRoomCharge({
    studio: validated.studio,
    room: validated.room,
    startAt: validated.startAt,
    hours,
  });
  const addonFees = Number(booking.addonFees || 0);
  const previousSubtotal = Number(booking.roomCharge || 0) + addonFees;
  const platformFeeRatio =
    previousSubtotal === 0 ? 0 : Number(booking.platformFee || 0) / previousSubtotal;
  const platformFee = (roomCharge + addonFees) * platformFeeRatio;
  const total = roomCharge + addonFees + platformFee;
  const newEndAt = validated.endAt;

  const oldLockIds = lockIdsForRange(
    booking.roomId,
    booking.startAt.toDate(),
    Number(booking.hours || 1),
    validated.studio
  );
  const newLockIds = lockIdsForRange(
    booking.roomId,
    validated.startAt,
    hours,
    validated.studio
  );

  await db.runTransaction(async (transaction) => {
    const latestSnap = await transaction.get(bookingRef);
    if (!latestSnap.exists) {
      throw new HttpsError("not-found", "Booking was not found.");
    }
    const latest = latestSnap.data() || {};
    if (latest.musicianId !== uid || latest.status !== "confirmed") {
      throw new HttpsError(
        "failed-precondition",
        "Only upcoming confirmed bookings can be rescheduled."
      );
    }
    const oldLockSnaps = await readLockSnaps({
      db,
      transaction,
      lockIds: oldLockIds,
    });
    await claimLocksInTransaction({
      db,
      transaction,
      lockIds: newLockIds,
      bookingId,
      roomId: booking.roomId,
      studioId: booking.studioId,
      musicianId: uid,
      startAt: validated.startAt,
      endAt: newEndAt,
      expiresAt: newEndAt,
      skipBookingIds: [bookingId],
    });

    deleteOwnedLockSnaps({
      bookingId,
      snaps: oldLockSnaps.filter((snap) => !newLockIds.includes(snap.id)),
      writer: transaction,
    });

    transaction.update(bookingRef, {
      startAt: admin.firestore.Timestamp.fromDate(validated.startAt),
      endAt: admin.firestore.Timestamp.fromDate(newEndAt),
      hours,
      hourlyRate,
      roomCharge,
      platformFee,
      total,
      holdExpiresAt: admin.firestore.Timestamp.fromDate(newEndAt),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    for (const lockId of newLockIds) {
      transaction.set(
        db.collection("slotLocks").doc(lockId),
        {
          confirmed: true,
          expiresAt: admin.firestore.Timestamp.fromDate(newEndAt),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
    }
  });

  return { bookingId, status: "confirmed", total };
});

/**
 * Sweeps expired unpaid booking holds and releases slotLocks.
 */
exports.expireBookingHolds = onSchedule("every 5 minutes", async () => {
  const now = admin.firestore.Timestamp.now();
  const statuses = ["awaitingPayment", "requested"];
  for (const status of statuses) {
    const snap = await db
      .collection("bookings")
      .where("status", "==", status)
      .where("holdExpiresAt", "<=", now)
      .limit(100)
      .get();

    for (const doc of snap.docs) {
      const booking = doc.data() || {};
      try {
        await expireSingleHold(doc.id, booking);
      } catch (error) {
        console.error("Failed to expire hold", doc.id, error);
      }
    }
  }

  return null;
});

async function writeMusicianNotice({
  bookingId,
  booking,
  type,
  title,
  message,
}) {
  if (!booking.musicianId || booking.musicianId === "walk-in") return;
  const noticeId = `${bookingId}_${type}`;
  const noticeRef = db.collection("notifications").doc(noticeId);
  const existing = await noticeRef.get();
  if (existing.exists) return;
  await noticeRef.set({
    musicianId: booking.musicianId,
    ownerId: booking.ownerId || "",
    recipientUid: booking.musicianId,
    bookingId,
    paymentId: booking.paymentId || null,
    type,
    title,
    message,
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

/**
 * Studio owner accepts or declines a request-to-book hold.
 * Accept starts a new 15-minute payment hold. Decline releases locks.
 */
exports.respondToBookingRequest = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const profile = await loadActiveProfile(db, uid);
  const data = request.data || {};
  const bookingId = String(data.bookingId || "").trim();
  const action = String(data.action || "").trim();
  const reason = String(data.reason || "").trim();
  if (!bookingId || (action !== "accept" && action !== "decline")) {
    throw new HttpsError(
      "invalid-argument",
      "bookingId and action (accept or decline) are required."
    );
  }
  if (action === "decline" && !reason) {
    throw new HttpsError("invalid-argument", "A decline reason is required.");
  }

  const bookingRef = db.collection("bookings").doc(bookingId);
  const bookingSnap = await bookingRef.get();
  if (!bookingSnap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = bookingSnap.data() || {};
  const isOwner = profile.role === "admin" && booking.ownerId === uid;
  if (!isOwner && profile.role !== "superAdmin") {
    throw new HttpsError("permission-denied", "You cannot respond to this request.");
  }
  if (booking.status !== "requested") {
    throw new HttpsError("failed-precondition", "This booking is not awaiting a request decision.");
  }
  const holdExpiresAt = booking.holdExpiresAt && booking.holdExpiresAt.toDate
    ? booking.holdExpiresAt.toDate().getTime()
    : 0;
  if (holdExpiresAt <= Date.now()) {
    await expireSingleHold(bookingId, booking);
    throw new HttpsError("failed-precondition", "This request has expired.");
  }

  const studioSnap = await db.collection("studios").doc(booking.studioId).get();
  const studio = studioSnap.exists ? studioSnap.data() || {} : {};
  const lockIds = lockIdsForRange(
    booking.roomId,
    booking.startAt.toDate(),
    Number(booking.hours || 1),
    studio
  );

  if (action === "accept") {
    const paymentHoldExpiresAt = new Date(Date.now() + HOLD_TTL_MS);
    await db.runTransaction(async (transaction) => {
      const latestSnap = await transaction.get(bookingRef);
      if (!latestSnap.exists) {
        throw new HttpsError("not-found", "Booking was not found.");
      }
      const latest = latestSnap.data() || {};
      if (latest.status !== "requested") {
        throw new HttpsError("failed-precondition", "This booking is not awaiting a request decision.");
      }
      const lockSnaps = await readLockSnaps({ db, transaction, lockIds });
      transaction.update(bookingRef, {
        status: "awaitingPayment",
        holdExpiresAt: admin.firestore.Timestamp.fromDate(paymentHoldExpiresAt),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      for (const snap of lockSnaps) {
        if (!snap.exists) continue;
        const lock = snap.data() || {};
        if (lock.bookingId && lock.bookingId !== bookingId) continue;
        transaction.set(
          snap.ref,
          {
            expiresAt: admin.firestore.Timestamp.fromDate(paymentHoldExpiresAt),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );
      }
    });
    await writeMusicianNotice({
      bookingId,
      booking,
      type: "requestAccepted",
      title: "Request accepted",
      message: `${booking.studioName || "The studio"} accepted your request. Complete payment within 15 minutes.`,
    });
    return {
      bookingId,
      status: "awaitingPayment",
      holdExpiresAtMs: Date.now() + HOLD_TTL_MS,
    };
  }

  await db.runTransaction(async (transaction) => {
    const latestSnap = await transaction.get(bookingRef);
    if (!latestSnap.exists) {
      throw new HttpsError("not-found", "Booking was not found.");
    }
    const latest = latestSnap.data() || {};
    if (latest.status !== "requested") {
      throw new HttpsError("failed-precondition", "This booking is not awaiting a request decision.");
    }
    const lockSnaps = await readLockSnaps({ db, transaction, lockIds });
    transaction.update(bookingRef, {
      status: "declined",
      cancellationReason: reason,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    deleteOwnedLockSnaps({
      bookingId,
      snaps: lockSnaps,
      writer: transaction,
    });
  });
  await writeMusicianNotice({
    bookingId,
    booking,
    type: "requestDeclined",
    title: "Request declined",
    message: `${booking.studioName || "The studio"} declined your request. Reason: ${reason}`,
  });
  return { bookingId, status: "declined" };
});

exports.submitStudioReview = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  await loadActiveMusician(db, uid);
  const data = request.data || {};
  const bookingId = String(data.bookingId || "").trim();
  const rating = Number(data.rating);
  const comment = String(data.comment || "").trim();
  if (!bookingId || !Number.isInteger(rating) || rating < 1 || rating > 5) {
    throw new HttpsError("invalid-argument", "bookingId and a 1-5 rating are required.");
  }
  if (comment.length > 800) {
    throw new HttpsError("invalid-argument", "Review comment is too long.");
  }

  const bookingSnap = await db.collection("bookings").doc(bookingId).get();
  if (!bookingSnap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = bookingSnap.data() || {};
  if (booking.musicianId !== uid) {
    throw new HttpsError("permission-denied", "You can only review your own completed session.");
  }
  if (booking.status !== "completed") {
    throw new HttpsError("failed-precondition", "Reviews are available after the session is completed.");
  }

  const reviewRef = db.collection("reviews").doc(bookingId);
  const existing = await reviewRef.get();
  if (existing.exists) {
    throw new HttpsError("already-exists", "This session already has a review.");
  }

  await reviewRef.set({
    studioId: booking.studioId,
    bookingId,
    musicianId: uid,
    musicianName: booking.musicianName || "",
    rating,
    comment,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  const reviewsSnap = await db
    .collection("reviews")
    .where("studioId", "==", booking.studioId)
    .get();
  let total = 0;
  let reviewCount = 0;
  for (const doc of reviewsSnap.docs) {
    const review = doc.data() || {};
    if (review.hidden === true) continue;
    total += Number(review.rating || 0);
    reviewCount += 1;
  }
  const averageRating = reviewCount === 0 ? 0 : total / reviewCount;
  await db.collection("studios").doc(booking.studioId).update({
    averageRating,
    reviewCount,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { reviewId: bookingId, averageRating, reviewCount };
});

exports.syncMusicianSessionReminders = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  await loadActiveMusician(db, uid);
  const now = Date.now();
  const soon = now + 24 * 60 * 60 * 1000;
  const snap = await db
    .collection("bookings")
    .where("musicianId", "==", uid)
    .where("status", "==", "confirmed")
    .get();

  let created = 0;
  for (const doc of snap.docs) {
    const booking = doc.data() || {};
    const startMs = booking.startAt && booking.startAt.toDate
      ? booking.startAt.toDate().getTime()
      : 0;
    if (startMs <= now || startMs > soon) continue;
    const noticeId = `${doc.id}_sessionReminder`;
    const noticeRef = db.collection("notifications").doc(noticeId);
    const existing = await noticeRef.get();
    if (existing.exists) continue;
    await noticeRef.set({
      musicianId: uid,
      ownerId: booking.ownerId || "",
      recipientUid: uid,
      bookingId: doc.id,
      paymentId: booking.paymentId || null,
      type: "sessionReminder",
      title: "Session reminder",
      message: `${booking.studioName || "Your studio"} starts ${booking.startAt.toDate().toISOString()}.`,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    created += 1;
  }
  return { created };
});

async function refreshStudioRating(studioId) {
  const reviewsSnap = await db
    .collection("reviews")
    .where("studioId", "==", studioId)
    .get();
  let total = 0;
  let reviewCount = 0;
  for (const doc of reviewsSnap.docs) {
    const review = doc.data() || {};
    if (review.hidden === true) continue;
    total += Number(review.rating || 0);
    reviewCount += 1;
  }
  const averageRating = reviewCount === 0 ? 0 : total / reviewCount;
  await db.collection("studios").doc(studioId).update({
    averageRating,
    reviewCount,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { averageRating, reviewCount };
}

exports.openBookingDispute = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const profile = await loadActiveProfile(db, uid);
  const data = request.data || {};
  const bookingId = String(data.bookingId || "").trim();
  const reason = String(data.reason || "").trim();
  if (!bookingId || !reason) {
    throw new HttpsError("invalid-argument", "bookingId and reason are required.");
  }
  if (reason.length > 800) {
    throw new HttpsError("invalid-argument", "Reason is too long.");
  }
  const bookingSnap = await db.collection("bookings").doc(bookingId).get();
  if (!bookingSnap.exists) {
    throw new HttpsError("not-found", "Booking was not found.");
  }
  const booking = bookingSnap.data() || {};
  const isMusician = profile.role === "musician" && booking.musicianId === uid;
  const isOwner = profile.role === "admin" && booking.ownerId === uid;
  if (!isMusician && !isOwner) {
    throw new HttpsError("permission-denied", "You can only dispute your own booking.");
  }
  const existing = await db
    .collection("disputes")
    .where("bookingId", "==", bookingId)
    .where("status", "==", "open")
    .limit(1)
    .get();
  if (!existing.empty) {
    throw new HttpsError("already-exists", "This booking already has an open dispute.");
  }
  const ref = db.collection("disputes").doc();
  await ref.set({
    bookingId,
    studioId: booking.studioId || "",
    studioName: booking.studioName || "",
    musicianId: booking.musicianId || "",
    ownerId: booking.ownerId || "",
    openedBy: uid,
    openedByRole: profile.role,
    reason,
    status: "open",
    resolution: "",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  await db.collection("auditLogs").add({
    type: "openBookingDispute",
    actorUid: uid,
    bookingId,
    studioId: booking.studioId || null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { disputeId: ref.id, status: "open" };
});

exports.resolveBookingDispute = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  await requireActiveSuperAdmin(db, uid);
  const data = request.data || {};
  const disputeId = String(data.disputeId || "").trim();
  const status = String(data.status || "").trim();
  const resolution = String(data.resolution || "").trim();
  if (!disputeId || (status !== "resolved" && status !== "dismissed")) {
    throw new HttpsError("invalid-argument", "disputeId and a resolve/dismiss status are required.");
  }
  if (!resolution) {
    throw new HttpsError("invalid-argument", "A resolution note is required.");
  }
  const ref = db.collection("disputes").doc(disputeId);
  const snap = await ref.get();
  if (!snap.exists) {
    throw new HttpsError("not-found", "Dispute was not found.");
  }
  const dispute = snap.data() || {};
  if (dispute.status !== "open") {
    throw new HttpsError("failed-precondition", "Only open disputes can be closed.");
  }
  await ref.update({
    status,
    resolution,
    resolvedBy: uid,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  await db.collection("auditLogs").add({
    type: "resolveBookingDispute",
    actorUid: uid,
    bookingId: dispute.bookingId || null,
    studioId: dispute.studioId || null,
    status,
    reason: resolution,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { disputeId, status };
});

exports.reportStudioReview = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  const profile = await loadActiveProfile(db, uid);
  if (profile.role !== "musician" && profile.role !== "admin") {
    throw new HttpsError("permission-denied", "Only musicians and studio owners can report reviews.");
  }
  const data = request.data || {};
  const reviewId = String(data.reviewId || "").trim();
  const reason = String(data.reason || "").trim();
  if (!reviewId || !reason) {
    throw new HttpsError("invalid-argument", "reviewId and reason are required.");
  }
  if (reason.length > 800) {
    throw new HttpsError("invalid-argument", "Reason is too long.");
  }
  const reviewSnap = await db.collection("reviews").doc(reviewId).get();
  if (!reviewSnap.exists) {
    throw new HttpsError("not-found", "Review was not found.");
  }
  const review = reviewSnap.data() || {};
  if (review.musicianId === uid) {
    throw new HttpsError("failed-precondition", "You cannot report your own review.");
  }
  const reportId = `${reviewId}_${uid}`;
  const reportRef = db.collection("reviewReports").doc(reportId);
  const existing = await reportRef.get();
  if (existing.exists) {
    throw new HttpsError("already-exists", "You already reported this review.");
  }
  await reportRef.set({
    reviewId,
    studioId: review.studioId || "",
    reporterId: uid,
    reason,
    status: "open",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { reportId, status: "open" };
});

exports.moderateStudioReview = onCall(async (request) => {
  const uid = request.auth && request.auth.uid;
  await requireActiveSuperAdmin(db, uid);
  const data = request.data || {};
  const reviewId = String(data.reviewId || "").trim();
  const action = String(data.action || "").trim();
  if (!reviewId || (action !== "hide" && action !== "restore" && action !== "dismiss")) {
    throw new HttpsError("invalid-argument", "reviewId and a moderation action are required.");
  }
  const reviewRef = db.collection("reviews").doc(reviewId);
  const reviewSnap = await reviewRef.get();
  if (!reviewSnap.exists) {
    throw new HttpsError("not-found", "Review was not found.");
  }
  const review = reviewSnap.data() || {};
  if (action === "hide" || action === "restore") {
    await reviewRef.update({
      hidden: action === "hide",
      moderatedBy: uid,
      moderatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await refreshStudioRating(review.studioId);
  }
  const reports = await db
    .collection("reviewReports")
    .where("reviewId", "==", reviewId)
    .where("status", "==", "open")
    .get();
  const nextStatus = action === "dismiss" ? "dismissed" : "actioned";
  const batch = db.batch();
  for (const doc of reports.docs) {
    batch.update(doc.ref, {
      status: nextStatus,
      moderatedBy: uid,
      moderatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  await db.collection("auditLogs").add({
    type: "moderateStudioReview",
    actorUid: uid,
    studioId: review.studioId || null,
    status: action,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { reviewId, action };
});

function fcmTokensOf(user) {
  const raw = user && Array.isArray(user.fcmTokens) ? user.fcmTokens : [];
  const tokens = [];
  for (const value of raw) {
    if (typeof value !== "string") continue;
    const token = value.trim();
    if (!token || tokens.includes(token)) continue;
    tokens.push(token);
  }
  return tokens.slice(-8);
}

exports.sendPushOnNotification = onDocumentCreated(
  "notifications/{notificationId}",
  async (event) => {
    const snap = event.data;
    const data = snap && snap.data();
    if (!data) return;
    const recipientUid = String(
      data.recipientUid || data.musicianId || ""
    ).trim();
    if (!recipientUid || recipientUid === "walk-in") return;

    const userSnap = await db.collection("users").doc(recipientUid).get();
    if (!userSnap.exists) return;
    const tokens = fcmTokensOf(userSnap.data() || {});
    if (!tokens.length) return;

    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: String(data.title || "BandAr"),
        body: String(data.message || ""),
      },
      data: {
        type: String(data.type || ""),
        bookingId: String(data.bookingId || ""),
        notificationId: String(event.params.notificationId || ""),
      },
      android: { priority: "high" },
    });

    const stale = [];
    response.responses.forEach((result, index) => {
      if (result.success) return;
      const code = result.error && result.error.code;
      if (
        code === "messaging/invalid-registration-token" ||
        code === "messaging/registration-token-not-registered"
      ) {
        stale.push(tokens[index]);
      }
    });
    if (!stale.length) return;
    await userSnap.ref.update({
      fcmTokens: admin.firestore.FieldValue.arrayRemove(...stale),
    });
  }
);

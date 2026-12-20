const admin = require("firebase-admin");
const { HttpsError } = require("firebase-functions/v2/https");

const HOLD_TTL_MS = 15 * 60 * 1000;
const REQUEST_TTL_MS = 24 * 60 * 60 * 1000;
const MIN_HOURS = 1;
const MAX_HOURS = 12;
const DEFAULT_TIME_ZONE = "Asia/Manila";
const MANILA_OFFSET_MS = 8 * 60 * 60 * 1000;

const WEEKDAY_KEYS = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];
const OCCUPYING_STATUSES = [
  "awaitingPayment",
  "pendingVerification",
  "confirmed",
  "requested",
];

function studioOffsetMs(studio) {
  const tz = studio && studio.timezone ? String(studio.timezone) : DEFAULT_TIME_ZONE;
  return tz === "UTC" ? 0 : MANILA_OFFSET_MS;
}

function studioWallDate(instant, studio) {
  return new Date(instant.getTime() + studioOffsetMs(studio));
}

function weekdayKey(wallDate) {
  return WEEKDAY_KEYS[wallDate.getUTCDay() === 0 ? 6 : wallDate.getUTCDay() - 1];
}

function parseHmToMinutes(value) {
  if (!value || typeof value !== "string") return null;
  const parts = value.split(":");
  if (parts.length < 2) return null;
  const hour = Number(parts[0]);
  const minute = Number(parts[1]);
  if (!Number.isFinite(hour) || !Number.isFinite(minute)) return null;
  return hour * 60 + minute;
}

function pad2(n) {
  return String(n).padStart(2, "0");
}

function lockIdFor(roomId, slotStart, studio) {
  const wall = studioWallDate(slotStart, studio);
  const y = wall.getUTCFullYear();
  const m = pad2(wall.getUTCMonth() + 1);
  const d = pad2(wall.getUTCDate());
  const h = pad2(wall.getUTCHours());
  return `${roomId}_${y}${m}${d}${h}`;
}

function lockIdsForRange(roomId, startAt, hours, studio) {
  const ids = [];
  for (let i = 0; i < hours; i += 1) {
    const slot = new Date(startAt.getTime() + i * 60 * 60 * 1000);
    ids.push(lockIdFor(roomId, slot, studio));
  }
  return ids;
}

function isWholeStudioHour(startAt, studio) {
  const wall = studioWallDate(startAt, studio);
  return wall.getUTCMinutes() === 0 && wall.getUTCSeconds() === 0;
}

function isWithinOpenHours(studio, startAt, endAt) {
  if (!(startAt instanceof Date) || !(endAt instanceof Date)) return false;
  if (!(startAt < endAt)) return false;

  const startWall = studioWallDate(startAt, studio);
  const endWall = studioWallDate(endAt, studio);
  const endsAtMidnight =
    endWall.getUTCHours() === 0 && endWall.getUTCMinutes() === 0;
  if (weekdayKey(startWall) !== weekdayKey(endWall) && !endsAtMidnight) {
    return false;
  }

  const weekly = studio.weeklyHours || {};
  let hours = weekly[weekdayKey(startWall)];
  if (!hours) {
    hours = { open: "10:00", close: "22:00" };
  }
  if (hours.closed === "true" || hours.closed === true) return false;

  const openMinutes = parseHmToMinutes(hours.open);
  const closeMinutes = parseHmToMinutes(hours.close);
  if (openMinutes == null || closeMinutes == null) return false;
  if (closeMinutes <= openMinutes) return false;

  const startMinutes = startWall.getUTCHours() * 60 + startWall.getUTCMinutes();
  let endMinutes = endWall.getUTCHours() * 60 + endWall.getUTCMinutes();
  if (endMinutes === 0 && endAt > startAt) {
    endMinutes = 24 * 60;
  }
  return startMinutes >= openMinutes && endMinutes <= closeMinutes;
}

function overlaps(aStart, aEnd, bStart, bEnd) {
  return aStart < bEnd && aEnd > bStart;
}

function requireMusician(uid, profile) {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Authentication is required.");
  }
  if (!profile || profile.role !== "musician" || profile.status !== "active") {
    throw new HttpsError(
      "permission-denied",
      "Only an active musician can perform this booking operation."
    );
  }
}

async function loadActiveMusician(db, uid) {
  const snap = await db.collection("users").doc(uid).get();
  if (!snap.exists) {
    throw new HttpsError("permission-denied", "User profile was not found.");
  }
  const profile = snap.data() || {};
  requireMusician(uid, profile);
  return profile;
}

async function loadActiveProfile(db, uid) {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Authentication is required.");
  }
  const snap = await db.collection("users").doc(uid).get();
  if (!snap.exists) {
    throw new HttpsError("permission-denied", "User profile was not found.");
  }
  const profile = snap.data() || {};
  if (profile.status !== "active") {
    throw new HttpsError("permission-denied", "This account is suspended.");
  }
  return profile;
}

function bookingOccupies(booking, nowMs) {
  if (!booking) return false;
  if (booking.status === "confirmed" || booking.status === "pendingVerification") {
    return true;
  }
  if (booking.status !== "awaitingPayment" && booking.status !== "requested") {
    return false;
  }
  const hold = booking.holdExpiresAt && booking.holdExpiresAt.toDate
    ? booking.holdExpiresAt.toDate().getTime()
    : 0;
  return hold > nowMs;
}

function readDate(value) {
  if (!value) return null;
  if (value.toDate) return value.toDate();
  if (value instanceof Date) return value;
  return null;
}

async function assertNoOverlappingBookings({
  db,
  transaction,
  roomId,
  startAt,
  endAt,
  skipBookingIds = [],
}) {
  const query = db
    .collection("bookings")
    .where("roomId", "==", roomId)
    .where("status", "in", OCCUPYING_STATUSES)
    .where("startAt", "<", admin.firestore.Timestamp.fromDate(endAt));

  const snap = transaction ? await transaction.get(query) : await query.get();
  const nowMs = Date.now();
  for (const doc of snap.docs) {
    if (skipBookingIds.includes(doc.id)) continue;
    const booking = doc.data() || {};
    if (!bookingOccupies(booking, nowMs)) continue;
    const existingStart = readDate(booking.startAt);
    const existingEnd = readDate(booking.endAt);
    if (!existingStart || !existingEnd) continue;
    if (overlaps(startAt, endAt, existingStart, existingEnd)) {
      throw new HttpsError("aborted", "That time slot is already booked.");
    }
  }
}

async function validateBookingWindow({
  db,
  studioId,
  roomId,
  startAt,
  hours,
  requireApproved = true,
}) {
  if (!Number.isInteger(hours) || hours < MIN_HOURS || hours > MAX_HOURS) {
    throw new HttpsError(
      "invalid-argument",
      `Booking duration must be between ${MIN_HOURS} and ${MAX_HOURS} hours.`
    );
  }
  if (!(startAt instanceof Date) || Number.isNaN(startAt.getTime())) {
    throw new HttpsError("invalid-argument", "A valid start time is required.");
  }
  if (!(startAt.getTime() > Date.now())) {
    throw new HttpsError("failed-precondition", "Choose a future date and time.");
  }

  const endAt = new Date(startAt.getTime() + hours * 60 * 60 * 1000);

  const studioSnap = await db.collection("studios").doc(studioId).get();
  if (!studioSnap.exists) {
    throw new HttpsError("not-found", "Studio was not found.");
  }
  const studio = studioSnap.data() || {};
  if (requireApproved && studio.status !== "approved") {
    throw new HttpsError(
      "failed-precondition",
      "This studio is not available for booking."
    );
  }

  if (!isWholeStudioHour(startAt, studio)) {
    throw new HttpsError(
      "invalid-argument",
      "Bookings must start on the hour in the studio timezone."
    );
  }

  const roomSnap = await db
    .collection("studios")
    .doc(studioId)
    .collection("rooms")
    .doc(roomId)
    .get();
  if (!roomSnap.exists) {
    throw new HttpsError("not-found", "Room was not found.");
  }
  const room = roomSnap.data() || {};
  if (room.isActive === false) {
    throw new HttpsError(
      "failed-precondition",
      "This room is not currently available."
    );
  }

  if (!isWithinOpenHours(studio, startAt, endAt)) {
    throw new HttpsError(
      "failed-precondition",
      "Selected time is outside studio open hours."
    );
  }

  const blocksSnap = await db
    .collection("studios")
    .doc(studioId)
    .collection("scheduleBlocks")
    .where("roomId", "==", roomId)
    .where("startAt", "<", admin.firestore.Timestamp.fromDate(endAt))
    .get();

  for (const doc of blocksSnap.docs) {
    const block = doc.data() || {};
    const blockStart = readDate(block.startAt);
    const blockEnd = readDate(block.endAt);
    if (!blockStart || !blockEnd) continue;
    if (blockEnd <= startAt) continue;
    if (overlaps(startAt, endAt, blockStart, blockEnd)) {
      throw new HttpsError(
        "failed-precondition",
        "That time is blocked by the studio schedule."
      );
    }
  }

  await assertNoOverlappingBookings({
    db,
    roomId,
    startAt,
    endAt,
  });

  return { studio, room, studioId, roomId, startAt, endAt, hours };
}

async function claimLocksInTransaction({
  db,
  transaction,
  lockIds,
  bookingId,
  roomId,
  studioId,
  musicianId,
  startAt,
  endAt,
  expiresAt,
  skipBookingIds = [],
}) {
  const now = Date.now();
  const reclaimedBookingIds = new Set();

  await assertNoOverlappingBookings({
    db,
    transaction,
    roomId,
    startAt,
    endAt,
    skipBookingIds,
  });

  for (const lockId of lockIds) {
    const lockRef = db.collection("slotLocks").doc(lockId);
    const lockSnap = await transaction.get(lockRef);
    if (!lockSnap.exists) continue;

    const lock = lockSnap.data() || {};
    if (skipBookingIds.includes(lock.bookingId)) continue;

    const lockExpires = lock.expiresAt && lock.expiresAt.toDate
      ? lock.expiresAt.toDate().getTime()
      : null;

    if (lockExpires != null && lockExpires > now) {
      throw new HttpsError(
        "aborted",
        "That time slot was just taken. Pick another time."
      );
    }

    if (lock.bookingId) {
      reclaimedBookingIds.add(lock.bookingId);
    }
  }

  for (const oldBookingId of reclaimedBookingIds) {
    if (skipBookingIds.includes(oldBookingId)) continue;
    const oldRef = db.collection("bookings").doc(oldBookingId);
    const oldSnap = await transaction.get(oldRef);
    if (!oldSnap.exists) continue;
    const old = oldSnap.data() || {};
    if (old.status === "awaitingPayment" || old.status === "requested") {
      transaction.update(oldRef, {
        status: "expired",
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    } else if (
      old.status === "confirmed" ||
      old.status === "pendingVerification"
    ) {
      throw new HttpsError("aborted", "That time slot is already booked.");
    }
  }

  for (const lockId of lockIds) {
    transaction.set(db.collection("slotLocks").doc(lockId), {
      bookingId,
      roomId,
      studioId,
      musicianId,
      startAt: admin.firestore.Timestamp.fromDate(startAt),
      endAt: admin.firestore.Timestamp.fromDate(endAt),
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
      confirmed: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
}

async function readLockSnaps({ db, transaction, lockIds }) {
  const snaps = [];
  for (const lockId of lockIds) {
    const ref = db.collection("slotLocks").doc(lockId);
    snaps.push(transaction ? await transaction.get(ref) : await ref.get());
  }
  return snaps;
}

function deleteOwnedLockSnaps({ bookingId, snaps, writer }) {
  for (const snap of snaps) {
    if (!snap.exists) continue;
    const lock = snap.data() || {};
    if (lock.bookingId && lock.bookingId !== bookingId) continue;
    writer.delete(snap.ref);
  }
}

async function releaseLocksForBooking({ db, bookingId, lockIds, writer }) {
  const snaps = await readLockSnaps({
    db,
    transaction: writer && writer.get ? writer : null,
    lockIds,
  });
  if (writer) {
    deleteOwnedLockSnaps({ bookingId, snaps, writer });
    return;
  }
  for (const snap of snaps) {
    if (!snap.exists) continue;
    const lock = snap.data() || {};
    if (lock.bookingId && lock.bookingId !== bookingId) continue;
    await snap.ref.delete();
  }
}

function multiplierForHour(studio, hour) {
  const peakStart = Number(studio && studio.peakStartHour != null ? studio.peakStartHour : 18);
  const peakEnd = Number(studio && studio.peakEndHour != null ? studio.peakEndHour : 22);
  let peak = Number(studio && studio.peakMultiplier != null ? studio.peakMultiplier : 1);
  let offPeak = Number(studio && studio.offPeakMultiplier != null ? studio.offPeakMultiplier : 1);
  if (!(peak > 0)) peak = 1;
  if (!(offPeak > 0)) offPeak = 1;
  if (peakStart === peakEnd) return offPeak;
  const inPeak = peakStart < peakEnd
    ? hour >= peakStart && hour < peakEnd
    : hour >= peakStart || hour < peakEnd;
  return inPeak ? peak : offPeak;
}

function computeRoomCharge({ studio, room, startAt, hours }) {
  const blockHours = Number(room.blockHours || 0);
  const blockRate = Number(room.blockRate || 0);
  if (blockHours > 0 && blockRate > 0 && hours === blockHours) {
    return blockRate;
  }
  let total = 0;
  const hourlyRate = Number(room.hourlyRate || 0);
  for (let i = 0; i < hours; i += 1) {
    const slot = new Date(startAt.getTime() + i * 60 * 60 * 1000);
    const wall = studioWallDate(slot, studio);
    total += hourlyRate * multiplierForHour(studio, wall.getUTCHours());
  }
  return total;
}

function computeRefundAmount({ booking, studio, actorIsOwner }) {
  if (actorIsOwner) return 0;
  if (booking.status !== "confirmed") return 0;
  const startAt = readDate(booking.startAt);
  if (!startAt) return 0;
  const hoursUntil = (startAt.getTime() - Date.now()) / (60 * 60 * 1000);
  const notice = Number(studio.cancellationHoursNotice || 24);
  const percent = Number(studio.refundPercent || 0);
  if (hoursUntil >= notice) {
    return Number(booking.total || 0) * (percent / 100);
  }
  return 0;
}

module.exports = {
  HOLD_TTL_MS,
  REQUEST_TTL_MS,
  MIN_HOURS,
  MAX_HOURS,
  DEFAULT_TIME_ZONE,
  lockIdsForRange,
  loadActiveMusician,
  loadActiveProfile,
  validateBookingWindow,
  claimLocksInTransaction,
  readLockSnaps,
  deleteOwnedLockSnaps,
  releaseLocksForBooking,
  computeRefundAmount,
  computeRoomCharge,
  assertNoOverlappingBookings,
};

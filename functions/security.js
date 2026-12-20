const { HttpsError } = require("firebase-functions/v2/https");

async function loadUserProfile(db, uid) {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Authentication is required.");
  }
  const snap = await db.collection("users").doc(uid).get();
  if (!snap.exists) {
    throw new HttpsError("permission-denied", "User profile was not found.");
  }
  return snap.data() || {};
}

async function requireActiveSuperAdmin(db, uid) {
  const profile = await loadUserProfile(db, uid);
  if (profile.role !== "superAdmin" || profile.status !== "active") {
    throw new HttpsError(
      "permission-denied",
      "Only an active Super Admin can perform this operation."
    );
  }
  return profile;
}

async function requireActiveMusician(db, uid) {
  const profile = await loadUserProfile(db, uid);
  if (profile.role !== "musician" || profile.status !== "active") {
    throw new HttpsError(
      "permission-denied",
      "Only an active musician can perform this operation."
    );
  }
  return profile;
}

/**
 * Never allow an actor to change their own role or account status.
 */
function assertNotSelfPrivilegeChange(actorUid, targetUid, actionLabel) {
  if (!actorUid || !targetUid) {
    throw new HttpsError("invalid-argument", "Actor and target are required.");
  }
  if (actorUid === targetUid) {
    throw new HttpsError(
      "failed-precondition",
      `You cannot change your own ${actionLabel}.`
    );
  }
}

function assertValidAccountStatus(status) {
  if (status !== "active" && status !== "suspended" && status !== "banned") {
    throw new HttpsError(
      "invalid-argument",
      "Status must be active, suspended, or banned."
    );
  }
}

function assertValidPrivilegedRole(role) {
  if (role !== "admin" && role !== "superAdmin") {
    throw new HttpsError(
      "invalid-argument",
      "Role must be admin or superAdmin."
    );
  }
}

function assertValidStudioStatus(status) {
  const allowed = ["pending", "approved", "rejected", "suspended"];
  if (!allowed.includes(status)) {
    throw new HttpsError("invalid-argument", "Invalid studio status.");
  }
}

module.exports = {
  loadUserProfile,
  requireActiveSuperAdmin,
  requireActiveMusician,
  assertNotSelfPrivilegeChange,
  assertValidAccountStatus,
  assertValidPrivilegedRole,
  assertValidStudioStatus,
};

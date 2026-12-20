import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../core/utils/fcm_token_utils.dart';
import '../models/user_model.dart';

class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(FirestoreCollections.users);

  Future<UserModel?> getById(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _users
        .doc(uid)
        .get();
    if (!snap.exists) return null;
    return UserModel.fromDoc(snap);
  }

  Stream<UserModel?> watchById(String uid) {
    return _users.doc(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return UserModel.fromDoc(snap);
    });
  }

  Stream<List<UserModel>> watchAllUsers() {
    return _users.snapshots().map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<UserModel> users = snap.docs.map(UserModel.fromDoc).toList();
      users.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return users;
    });
  }

  Future<List<UserModel>> getAllUsers() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _users.get();
    final List<UserModel> users = snap.docs.map(UserModel.fromDoc).toList();
    users.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return users;
  }

  Future<void> createProfile(UserModel user) async {
    await _users.doc(user.uid).set(user.toMap(forCreate: true));
  }

  Future<void> updateProfile(UserModel user) async {
    // Defense in depth: profile updates never mutate role/status semantics
    // beyond echoing existing values required by security rules.
    await _users.doc(user.uid).update(user.toProfileUpdateMap());
  }

  Map<String, dynamic> _identityPatch(UserModel user) {
    return <String, dynamic>{
      'uid': user.uid,
      'email': user.email,
      'role': user.role,
      'status': user.status,
      if (user.createdBy != null) 'createdBy': user.createdBy,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Future<void> addFcmToken(UserModel user, String token) async {
    final UserModel? latest = await getById(user.uid);
    final List<String> current = latest?.fcmTokens ?? user.fcmTokens;
    await _users.doc(user.uid).update(<String, dynamic>{
      ..._identityPatch(user),
      'fcmTokens': FcmTokenUtils.add(current, token),
    });
  }

  Future<void> removeFcmToken(UserModel user, String token) async {
    final UserModel? latest = await getById(user.uid);
    final List<String> current = latest?.fcmTokens ?? user.fcmTokens;
    await _users.doc(user.uid).update(<String, dynamic>{
      ..._identityPatch(user),
      'fcmTokens': FcmTokenUtils.remove(current, token),
    });
  }

  /// Super Admin-only suspension/reactivation of *other* accounts.
  /// Callers must enforce actor != target; rules also block self status changes.
  Future<void> setStatus({
    required String uid,
    required String status,
    String? reason,
    String? actorUid,
  }) async {
    if (actorUid != null && actorUid == uid) {
      throw AuthFailure('You cannot change your own account status.');
    }
    if (status != AccountStatus.active &&
        status != AccountStatus.suspended &&
        status != AccountStatus.banned) {
      throw AuthFailure('Status must be active, suspended, or banned.');
    }
    await _users.doc(uid).update(<String, dynamic>{
      'status': status,
      'statusReason': reason,
      'updatedAt': FieldValue.serverTimestamp(),
      'statusChangedBy': ?actorUid,
    });
  }

  Future<bool> hasAnySuperAdmin() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _users
        .where('role', isEqualTo: UserRoles.superAdmin)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  Future<void> closeOwnAccount(UserModel user) async {
    await _users.doc(user.uid).update(<String, dynamic>{
      'uid': user.uid,
      'email': user.email,
      'role': user.role,
      'status': AccountStatus.closed,
      if (user.createdBy != null) 'createdBy': user.createdBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<UserModel> requireActiveProfile(String uid) async {
    final UserModel? profile = await getById(uid);
    if (profile == null) {
      throw AuthFailure(
        'Account profile was not found. Contact support or register again.',
      );
    }
    if (!profile.isActive) {
      throw AuthFailure(
        profile.status == AccountStatus.banned
            ? 'This account is banned. Contact the Super Admin.'
            : profile.status == AccountStatus.closed
            ? 'This account is closed.'
            : 'This account is suspended. Contact the Super Admin.',
      );
    }
    if (profile.role != UserRoles.musician &&
        profile.role != UserRoles.admin &&
        profile.role != UserRoles.superAdmin) {
      throw AuthFailure('Unrecognized account role.');
    }
    return profile;
  }
}

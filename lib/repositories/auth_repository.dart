import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../firebase_options.dart';
import '../models/user_model.dart';
import 'audit_repository.dart';
import 'user_repository.dart';

class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    UserRepository? userRepository,
    AuditRepository? auditRepository,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-southeast1'),
       _users = userRepository ?? UserRepository(),
       _audit = auditRepository ?? AuditRepository(firestore: firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final UserRepository _users;
  final AuditRepository _audit;

  static const String _provisionerAppName = 'bandar-provisioner';

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? user = credential.user;
      if (user == null) {
        throw AuthFailure('Sign-in failed. Please try again.');
      }

      try {
        return await _users.requireActiveProfile(user.uid);
      } catch (error) {
        await _auth.signOut();
        rethrow;
      }
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<UserModel> registerMusician({
    required String name,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
      final User? user = credential.user;
      if (user == null) {
        throw AuthFailure('Registration failed. Please try again.');
      }

      await user.updateDisplayName(name.trim());

      final UserModel profile = UserModel(
        uid: user.uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        mobileNumber: mobileNumber.trim(),
        role: UserRoles.musician,
        status: AccountStatus.active,
      );

      try {
        await _users.createProfile(profile);
      } catch (error) {
        await user.delete();
        throw AuthFailure(AuthExceptionMapper.messageOf(error));
      }

      try {
        await user.sendEmailVerification();
      } catch (_) {
        // The verify-email screen can resend if the first message fails.
      }

      return profile;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  Future<void> sendEmailVerification() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw AuthFailure('Sign in to verify your email.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<bool> reloadEmailVerification() async {
    final User? user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> closeAccount({
    required UserModel profile,
    required String password,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw AuthFailure('Sign in again to close this account.');
    }
    try {
      final AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      await _users.closeOwnAccount(profile);
      try {
        await user.delete();
      } catch (_) {
        await _auth.signOut();
      }
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<UserModel?> loadCurrentProfile() async {
    final User? user = _auth.currentUser;
    if (user == null) return null;
    return _users.requireActiveProfile(user.uid);
  }

  /// Bootstrap is open until platform/meta exists.
  /// Uses only a public meta doc so signed-out clients can check safely.
  Future<bool> isBootstrapAvailable() async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> meta = await _firestore
          .collection(FirestoreCollections.platform)
          .doc(FirestoreCollections.platformMetaDoc)
          .get();
      return !meta.exists;
    } catch (_) {
      // If rules/network fail closed, hide bootstrap rather than opening it.
      return false;
    }
  }

  /// Provisions Admin / Super Admin via Cloud Function (backend authorization).
  /// Falls back to secondary FirebaseApp only if the callable is unavailable.
  Future<UserModel> provisionSecureAccount({
    required UserModel actor,
    required String name,
    required String email,
    required String mobileNumber,
    required String temporaryPassword,
    required String role,
  }) async {
    if (!actor.isSuperAdmin || !actor.isActive) {
      throw AuthFailure('Only an active Super Admin can provision accounts.');
    }
    if (role != UserRoles.admin && role != UserRoles.superAdmin) {
      throw AuthFailure(
        'Only studio owner or Super Admin roles can be provisioned.',
      );
    }
    if (temporaryPassword.length < AppConstants.minPasswordLength) {
      throw AuthFailure(
        'Temporary password must be at least ${AppConstants.minPasswordLength} characters.',
      );
    }

    try {
      final HttpsCallableResult<dynamic> result = await _functions
          .httpsCallable('provisionPrivilegedAccount')
          .call(<String, dynamic>{
            'name': name.trim(),
            'email': email.trim().toLowerCase(),
            'mobileNumber': mobileNumber.trim(),
            'temporaryPassword': temporaryPassword,
            'role': role,
          });

      final Map<String, dynamic> data = Map<String, dynamic>.from(
        result.data as Map,
      );
      final String uid = data['uid'] as String? ?? '';
      if (uid.isEmpty) {
        throw AuthFailure(
          'Provisioning succeeded but no user id was returned.',
        );
      }

      final UserModel? profile = await _users.getById(uid);
      if (profile != null) return profile;

      return UserModel(
        uid: uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        mobileNumber: mobileNumber.trim(),
        role: role,
        status: AccountStatus.active,
        createdBy: actor.uid,
      );
    } on FirebaseFunctionsException catch (error) {
      if (_isCallableUnavailable(error)) {
        return _provisionViaSecondaryApp(
          actor: actor,
          name: name,
          email: email,
          mobileNumber: mobileNumber,
          temporaryPassword: temporaryPassword,
          role: role,
        );
      }
      throw AuthFailure(error.message ?? 'Could not provision the account.');
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  /// Suspends or reactivates a user (Auth disabled flag + Firestore status).
  Future<UserModel> setUserAccountStatus({
    required UserModel actor,
    required String targetUid,
    required String status,
    String? reason,
  }) async {
    if (!actor.isSuperAdmin || !actor.isActive) {
      throw AuthFailure(
        'Only an active Super Admin can change account status.',
      );
    }
    if (status != AccountStatus.active &&
        status != AccountStatus.suspended &&
        status != AccountStatus.banned) {
      throw AuthFailure('Status must be active, suspended, or banned.');
    }
    if (targetUid == actor.uid) {
      throw AuthFailure('You cannot change your own account status.');
    }

    try {
      await _functions.httpsCallable('setUserAccountStatus').call(
        <String, dynamic>{
          'uid': targetUid,
          'status': status,
          'reason': reason?.trim(),
        },
      );

      final UserModel? profile = await _users.getById(targetUid);
      if (profile == null) {
        throw AuthFailure('User profile was not found after status update.');
      }
      return profile;
    } on FirebaseFunctionsException catch (error) {
      if (_isCallableUnavailable(error)) {
        // Firestore-gated fallback when Cloud Functions are not deployed.
        // Login still rejects suspended profiles via requireActiveProfile.
        await _users.setStatus(
          uid: targetUid,
          status: status,
          reason: reason?.trim(),
          actorUid: actor.uid,
        );
        await _audit.record(
          type: 'setUserAccountStatus',
          actorUid: actor.uid,
          targetUid: targetUid,
          status: status,
          reason: reason,
        );
        final UserModel? profile = await _users.getById(targetUid);
        if (profile == null) {
          throw AuthFailure('User profile was not found after status update.');
        }
        return profile;
      }
      throw AuthFailure(error.message ?? 'Could not update account status.');
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  /// One-time bootstrap when no Super Admin exists and platform/meta is absent.
  Future<UserModel> bootstrapInitialSuperAdmin({
    required String name,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    if (!await isBootstrapAvailable()) {
      throw AuthFailure(
        'Bootstrap is closed. A Super Admin already exists or setup is complete.',
      );
    }

    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
      final User? user = credential.user;
      if (user == null) {
        throw AuthFailure('Could not create the Super Admin account.');
      }

      await user.updateDisplayName(name.trim());

      final UserModel profile = UserModel(
        uid: user.uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        mobileNumber: mobileNumber.trim(),
        role: UserRoles.superAdmin,
        status: AccountStatus.active,
        createdBy: 'bootstrap',
      );

      try {
        await _users.createProfile(profile);
        await _firestore
            .collection(FirestoreCollections.platform)
            .doc(FirestoreCollections.platformMetaDoc)
            .set(<String, dynamic>{
              'bootstrapComplete': true,
              'bootstrappedBy': user.uid,
              'completedAt': FieldValue.serverTimestamp(),
            });
      } catch (error) {
        // Roll back the Auth user so bootstrap can be retried cleanly.
        try {
          await user.delete();
        } catch (_) {
          await _auth.signOut();
        }
        throw AuthFailure(
          'Super Admin Auth user was created, but profile setup failed. '
          '${AuthExceptionMapper.messageOf(error)}',
        );
      }

      try {
        await user.sendEmailVerification();
      } catch (_) {}

      return profile;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<UserModel> _provisionViaSecondaryApp({
    required UserModel actor,
    required String name,
    required String email,
    required String mobileNumber,
    required String temporaryPassword,
    required String role,
  }) async {
    final FirebaseApp provisionerApp = await _obtainProvisionerApp();
    final FirebaseAuth provisionerAuth = FirebaseAuth.instanceFor(
      app: provisionerApp,
    );

    try {
      final UserCredential created = await provisionerAuth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: temporaryPassword,
          );
      final User? createdUser = created.user;
      if (createdUser == null) {
        throw AuthFailure('Could not create the provisioned account.');
      }

      await createdUser.updateDisplayName(name.trim());

      final UserModel profile = UserModel(
        uid: createdUser.uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        mobileNumber: mobileNumber.trim(),
        role: role,
        status: AccountStatus.active,
        createdBy: actor.uid,
      );

      try {
        await _users.createProfile(profile);
      } catch (error) {
        await createdUser.delete();
        throw AuthFailure(
          'Account Auth create succeeded but profile save failed. '
          'Auth user was rolled back. ${AuthExceptionMapper.messageOf(error)}',
        );
      }

      return profile;
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    } finally {
      try {
        await provisionerAuth.signOut();
      } catch (_) {}
    }
  }

  bool _isCallableUnavailable(FirebaseFunctionsException error) {
    final String code = error.code.toLowerCase();
    return code == 'not-found' ||
        code == 'unimplemented' ||
        code == 'unavailable';
  }

  Future<FirebaseApp> _obtainProvisionerApp() async {
    for (final FirebaseApp app in Firebase.apps) {
      if (app.name == _provisionerAppName) {
        return app;
      }
    }
    return Firebase.initializeApp(
      name: _provisionerAppName,
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

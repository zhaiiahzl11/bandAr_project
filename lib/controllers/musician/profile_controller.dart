import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/auth_exceptions.dart';
import '../../models/user_model.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/user_repository.dart';

class ProfileController extends ChangeNotifier {
  ProfileController({
    UserRepository? userRepository,
    StorageRepository? storageRepository,
  }) : _users = userRepository ?? UserRepository(),
       _storage = storageRepository ?? StorageRepository();

  final UserRepository _users;
  final StorageRepository _storage;
  final ImagePicker _picker = ImagePicker();

  bool isSubmitting = false;
  bool isUploadingPhoto = false;
  String? errorMessage;
  String? infoMessage;

  Future<UserModel?> loadCurrent(UserModel? current) async {
    if (current == null) return null;
    try {
      return await _users.getById(current.uid) ?? current;
    } catch (_) {
      return current;
    }
  }

  Future<({Uint8List bytes, String filename})?> pickPhoto() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1024,
      );
      if (file == null) return null;
      final Uint8List bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw AuthFailure('Selected photo is empty.');
      }
      errorMessage = null;
      return (bytes: bytes, filename: file.name);
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      notifyListeners();
      return null;
    } catch (error) {
      errorMessage = 'Could not open the photo picker.';
      notifyListeners();
      return null;
    }
  }

  Future<UserModel?> updateProfile({
    required UserModel current,
    required String name,
    required String mobileNumber,
    Uint8List? photoBytes,
    String? photoFilename,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();

    try {
      if (name.trim().isEmpty) {
        throw AuthFailure('Name is required.');
      }

      String? photoUrl = current.photoUrl;
      if (photoBytes != null && photoBytes.isNotEmpty) {
        isUploadingPhoto = true;
        notifyListeners();
        photoUrl = await _storage.uploadProfilePhoto(
          userId: current.uid,
          bytes: photoBytes,
          filename: photoFilename ?? 'profile.jpg',
        );
      }

      final UserModel updated = current.copyWith(
        name: name.trim(),
        mobileNumber: mobileNumber.trim(),
        photoUrl: photoUrl,
      );
      await _users.updateProfile(updated);

      try {
        await FirebaseAuth.instance.currentUser?.updateDisplayName(
          updated.name,
        );
      } catch (_) {
        // Firestore is the source of truth for the musician profile.
      }

      final UserModel persisted = await _users.getById(current.uid) ?? updated;
      infoMessage = 'Profile updated.';
      return persisted;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return null;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return null;
    } finally {
      isSubmitting = false;
      isUploadingPhoto = false;
      notifyListeners();
    }
  }
}

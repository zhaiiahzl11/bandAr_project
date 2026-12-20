import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../core/config/cloudinary_config.dart';
import '../core/utils/auth_exceptions.dart';

/// Studio image uploads via Cloudinary (free-tier unsigned preset).
class StorageRepository {
  StorageRepository({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;
  final Uuid _uuid = const Uuid();

  Future<String> uploadStudioImage({
    required String ownerId,
    required String studioId,
    required File file,
  }) async {
    if (!CloudinaryConfig.isConfigured) {
      throw AuthFailure(
        'Cloudinary is not configured. Set your cloud name and unsigned '
        'upload preset in lib/core/config/cloudinary_config.dart '
        '(or via --dart-define), then hot restart.',
      );
    }

    if (!await file.exists()) {
      throw AuthFailure('Selected image file was not found.');
    }

    final int size = await file.length();
    if (size <= 0) {
      throw AuthFailure('Selected image is empty.');
    }
    if (size > 5 * 1024 * 1024) {
      throw AuthFailure('Image must be under 5MB.');
    }

    try {
      final http.MultipartRequest request =
          http.MultipartRequest('POST', CloudinaryConfig.uploadUri())
            ..fields['upload_preset'] = CloudinaryConfig.resolvedUploadPreset
            ..fields['folder'] = 'bandar/studios/$ownerId/$studioId'
            ..files.add(
              await http.MultipartFile.fromPath(
                'file',
                file.path,
                filename: '${_uuid.v4()}.jpg',
              ),
            );

      final http.StreamedResponse streamed = await _http.send(request);
      final String body = await streamed.stream.bytesToString();

      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        throw AuthFailure(_cloudinaryErrorMessage(body, streamed.statusCode));
      }

      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw AuthFailure('Cloudinary returned an unexpected response.');
      }

      final String? secureUrl = decoded['secure_url'] as String?;
      final String? url = decoded['url'] as String?;
      final String? downloadUrl = secureUrl ?? url;
      if (downloadUrl == null || downloadUrl.isEmpty) {
        throw AuthFailure(
          'Cloudinary upload succeeded but no image URL was returned.',
        );
      }
      return downloadUrl;
    } on AuthFailure {
      rethrow;
    } on SocketException {
      throw AuthFailure('Network error while uploading to Cloudinary.');
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<String> uploadPaymentProof({
    required String musicianId,
    required String bookingId,
    required Uint8List bytes,
    required String filename,
  }) async {
    if (!CloudinaryConfig.isConfigured) {
      throw AuthFailure(
        'Image upload is not configured. Please try again later.',
      );
    }
    if (bytes.isEmpty) {
      throw AuthFailure('Selected screenshot is empty.');
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw AuthFailure('Screenshot must be under 5MB.');
    }

    try {
      final String safeName = filename.trim().isEmpty
          ? '${_uuid.v4()}.jpg'
          : filename.trim();
      final http.MultipartRequest request =
          http.MultipartRequest('POST', CloudinaryConfig.uploadUri())
            ..fields['upload_preset'] = CloudinaryConfig.resolvedUploadPreset
            ..fields['folder'] = 'bandar/payments/$musicianId/$bookingId'
            ..files.add(
              http.MultipartFile.fromBytes('file', bytes, filename: safeName),
            );

      final http.StreamedResponse streamed = await _http.send(request);
      final String body = await streamed.stream.bytesToString();

      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        throw AuthFailure(_cloudinaryErrorMessage(body, streamed.statusCode));
      }

      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw AuthFailure('Image upload returned an unexpected response.');
      }

      final String? secureUrl = decoded['secure_url'] as String?;
      final String? url = decoded['url'] as String?;
      final String? downloadUrl = secureUrl ?? url;
      if (downloadUrl == null || downloadUrl.isEmpty) {
        throw AuthFailure(
          'Screenshot upload succeeded but no image URL was returned.',
        );
      }
      return downloadUrl;
    } on AuthFailure {
      rethrow;
    } on SocketException {
      throw AuthFailure(
        'Network error while uploading the payment screenshot.',
      );
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<String> uploadProfilePhoto({
    required String userId,
    required Uint8List bytes,
    required String filename,
  }) async {
    if (!CloudinaryConfig.isConfigured) {
      throw AuthFailure(
        'Image upload is not configured. Please try again later.',
      );
    }
    if (bytes.isEmpty) {
      throw AuthFailure('Selected photo is empty.');
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw AuthFailure('Photo must be under 5MB.');
    }

    try {
      final String safeName = filename.trim().isEmpty
          ? '${_uuid.v4()}.jpg'
          : filename.trim();
      final http.MultipartRequest request =
          http.MultipartRequest('POST', CloudinaryConfig.uploadUri())
            ..fields['upload_preset'] = CloudinaryConfig.resolvedUploadPreset
            ..fields['folder'] = 'bandar/profiles/$userId'
            ..files.add(
              http.MultipartFile.fromBytes('file', bytes, filename: safeName),
            );

      final http.StreamedResponse streamed = await _http.send(request);
      final String body = await streamed.stream.bytesToString();

      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        throw AuthFailure(_cloudinaryErrorMessage(body, streamed.statusCode));
      }

      final Object? decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw AuthFailure('Image upload returned an unexpected response.');
      }

      final String? secureUrl = decoded['secure_url'] as String?;
      final String? url = decoded['url'] as String?;
      final String? downloadUrl = secureUrl ?? url;
      if (downloadUrl == null || downloadUrl.isEmpty) {
        throw AuthFailure(
          'Photo upload succeeded but no image URL was returned.',
        );
      }
      return downloadUrl;
    } on AuthFailure {
      rethrow;
    } on SocketException {
      throw AuthFailure('Network error while uploading the profile photo.');
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  /// Client apps cannot safely delete Cloudinary assets without an API secret.
  /// Studio image removal only unlinks the URL in Firestore.
  Future<void> deleteByUrl(String url) async {
    // Intentionally no-op for Cloudinary free/unsigned client setup.
  }

  String _cloudinaryErrorMessage(String body, int statusCode) {
    try {
      final Object? decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final Object? error = decoded['error'];
        if (error is Map<String, dynamic>) {
          final String? message = error['message'] as String?;
          if (message != null && message.isNotEmpty) {
            return 'Cloudinary upload failed: $message';
          }
        }
      }
    } catch (_) {}
    return 'Cloudinary upload failed (HTTP $statusCode). Check your cloud name and unsigned upload preset.';
  }
}

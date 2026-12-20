/// Cloudinary free-tier image hosting (unsigned client uploads).
///
/// Setup:
/// 1. Create a free Cloudinary account
/// 2. Copy your Cloud Name from the dashboard
/// 3. Settings → Upload → Add upload preset → Signing mode: Unsigned
///    Optional folder: `bandar/studios`
/// 4. Put the values below, or pass:
///    `--dart-define=CLOUDINARY_CLOUD_NAME=...`
///    `--dart-define=CLOUDINARY_UPLOAD_PRESET=...`
abstract final class CloudinaryConfig {
  static const String cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: '',
  );

  static const String uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: '',
  );

  /// Optional local defaults for demo builds (leave empty until configured).
  static const String localCloudName = 'qsbigia0';
  static const String localUploadPreset = 'bandar';

  static String get resolvedCloudName =>
      cloudName.isNotEmpty ? cloudName : localCloudName;

  static String get resolvedUploadPreset =>
      uploadPreset.isNotEmpty ? uploadPreset : localUploadPreset;

  static bool get isConfigured =>
      resolvedCloudName.isNotEmpty && resolvedUploadPreset.isNotEmpty;

  static Uri uploadUri() {
    return Uri.parse(
      'https://api.cloudinary.com/v1_1/$resolvedCloudName/image/upload',
    );
  }
}

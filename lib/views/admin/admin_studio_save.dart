import '../../controllers/admin/admin_studio_controller.dart';
import '../../models/studio_model.dart';

/// Saves one Studio section while keeping every other profile field unchanged.
Future<bool> saveAdminStudioFields(
  AdminStudioController controller, {
  String? name,
  String? address,
  String? city,
  String? contactNumber,
  String? description,
  String? houseRules,
  String? cancellationPolicy,
  int? cancellationHoursNotice,
  double? refundPercent,
  String? bookingMode,
  double? latitude,
  double? longitude,
  int? peakStartHour,
  int? peakEndHour,
  double? peakMultiplier,
  double? offPeakMultiplier,
}) {
  final StudioModel? studio = controller.studio;
  if (studio == null) return Future<bool>.value(false);
  return controller.createOrUpdateProfile(
    name: name ?? studio.name,
    address: address ?? studio.address,
    city: city ?? studio.city,
    contactNumber: contactNumber ?? studio.contactNumber,
    description: description ?? studio.description ?? '',
    houseRules: houseRules ?? studio.houseRules,
    cancellationPolicy: cancellationPolicy ?? studio.cancellationPolicy,
    cancellationHoursNotice:
        cancellationHoursNotice ?? studio.cancellationHoursNotice,
    refundPercent: refundPercent ?? studio.refundPercent,
    bookingMode: bookingMode ?? studio.bookingMode,
    latitude: latitude ?? studio.latitude,
    longitude: longitude ?? studio.longitude,
    peakStartHour: peakStartHour ?? studio.peakStartHour,
    peakEndHour: peakEndHour ?? studio.peakEndHour,
    peakMultiplier: peakMultiplier ?? studio.peakMultiplier,
    offPeakMultiplier: offPeakMultiplier ?? studio.offPeakMultiplier,
  );
}

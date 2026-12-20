import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/utils/location_utils.dart';
import '../../models/studio_model.dart';
import 'admin_studio_save.dart';
import 'widgets/admin_studio_save_bar.dart';

class AdminStudioLocationView extends StatefulWidget {
  const AdminStudioLocationView({super.key});

  @override
  State<AdminStudioLocationView> createState() =>
      _AdminStudioLocationViewState();
}

class _AdminStudioLocationViewState extends State<AdminStudioLocationView> {
  final MapController _map = MapController();
  LatLng? _pin;
  bool _hydrated = false;
  bool _locating = false;
  bool _moved = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _hydrate(StudioModel? studio) {
    if (_hydrated || studio == null) return;
    final GeoPoint? point = GeoUtils.studioPoint(studio);
    _pin = point == null
        ? const LatLng(14.5995, 120.9842)
        : LatLng(point.latitude, point.longitude);
    _hydrated = true;
  }

  bool _dirty(StudioModel studio) {
    if (_pin == null || !_moved) return false;
    if (!studio.hasCoordinates) return true;
    return (_pin!.latitude - studio.latitude!).abs() > 0.00001 ||
        (_pin!.longitude - studio.longitude!).abs() > 0.00001;
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final GeoPoint? point = await LocationUtils.currentPoint();
    if (!mounted) return;
    setState(() => _locating = false);
    if (point == null) {
      ToastService.warning(
        context,
        'Location is unavailable. Tap the map to drop a pin.',
      );
      return;
    }
    final LatLng next = LatLng(point.latitude, point.longitude);
    setState(() {
      _pin = next;
      _moved = true;
    });
    _map.move(next, 15);
  }

  Future<void> _save(AdminStudioController controller) async {
    final LatLng? pin = _pin;
    if (pin == null) return;
    final bool ok = await saveAdminStudioFields(
      controller,
      latitude: pin.latitude,
      longitude: pin.longitude,
    );
    if (!mounted) return;
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
    if (ok) setState(() => _moved = false);
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final StudioModel? studio = controller.studio;
    _hydrate(studio);
    if (studio == null || _pin == null) {
      return const EmptyState(
        title: 'Studio profile needed',
        message: 'Create the studio profile before pinning a location.',
      );
    }

    return UnsavedChangesGuard(
      isDirty: _dirty(studio),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(
              'Tap the map to place the studio pin. Musicians use this to find you.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _pin!,
                    initialZoom: 14,
                    onTap: (TapPosition tap, LatLng point) {
                      setState(() {
                        _pin = point;
                        _moved = true;
                      });
                    },
                  ),
                  children: <Widget>[
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.bandar_project',
                    ),
                    MarkerLayer(
                      markers: <Marker>[
                        Marker(
                          point: _pin!,
                          width: AppSpacing.thumb,
                          height: AppSpacing.thumb,
                          alignment: Alignment.bottomCenter,
                          child: const Icon(
                            Icons.location_on,
                            size: AppSpacing.thumb,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    SimpleAttributionLayer.singleLink(
                      text: 'OpenStreetMap contributors',
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppButton(
              label: 'Use current location',
              variant: AppButtonVariant.secondary,
              isLoading: _locating,
              onPressed: _locating ? null : _useCurrentLocation,
            ),
          ),
          AdminStudioSaveBar(
            visible: _dirty(studio),
            saving: controller.isSubmitting,
            onSave: () => _save(controller),
          ),
        ],
      ),
    );
  }
}

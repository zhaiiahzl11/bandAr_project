import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../controllers/musician/browse_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/geo_utils.dart';
import '../../../models/studio_model.dart';

class StudioMapPanel extends StatelessWidget {
  const StudioMapPanel({
    super.key,
    required this.results,
    required this.onStudioTap,
    this.userLocation,
  });

  final List<StudioSearchResult> results;
  final ValueChanged<StudioModel> onStudioTap;
  final GeoPoint? userLocation;

  @override
  Widget build(BuildContext context) {
    final List<Marker> markers = <Marker>[];
    LatLng center = const LatLng(14.5995, 120.9842);

    if (userLocation != null) {
      center = LatLng(userLocation!.latitude, userLocation!.longitude);
      markers.add(
        Marker(
          point: center,
          width: AppSpacing.iconLg,
          height: AppSpacing.iconLg,
          child: const Icon(Icons.my_location, color: AppColors.orangeHot),
        ),
      );
    }

    for (final StudioSearchResult result in results) {
      final GeoPoint? point = GeoUtils.studioPoint(result.studio);
      if (point == null) continue;
      final LatLng latLng = LatLng(point.latitude, point.longitude);
      if (markers.isEmpty) center = latLng;
      markers.add(
        Marker(
          point: latLng,
          width: AppSpacing.thumb,
          height: AppSpacing.thumb,
          child: GestureDetector(
            onTap: () => onStudioTap(result.studio),
            child: Column(
              children: [
                const Icon(Icons.location_on, color: AppColors.orangeHot),
                Text(
                  result.studio.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: SizedBox(
        height: AppSpacing.mapHeight,
        child: FlutterMap(
          options: MapOptions(initialCenter: center, initialZoom: 11),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.bandar_project',
            ),
            MarkerLayer(markers: markers),
            SimpleAttributionLayer.singleLink(
              text: 'OpenStreetMap contributors',
            ),
          ],
        ),
      ),
    );
  }
}

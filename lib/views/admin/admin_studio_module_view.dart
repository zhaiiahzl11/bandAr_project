import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import 'admin_studio_hub_view.dart';
import 'widgets/admin_ui.dart';
import 'widgets/room_editor_dialog.dart';

class AdminStudioModuleView extends StatelessWidget {
  const AdminStudioModuleView({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  bool get _isHub {
    final String path = location.split('?').first;
    return path == AppRoutes.adminStudio || path == '${AppRoutes.adminStudio}/';
  }

  String get _title {
    if (location.startsWith(AppRoutes.adminStudioLocation)) return 'Location';
    if (location.startsWith(AppRoutes.adminStudioPhotos)) return 'Photos';
    if (location.startsWith(AppRoutes.adminStudioRooms)) {
      return 'Rooms & pricing';
    }
    if (location.startsWith(AppRoutes.adminStudioSchedule)) {
      return 'Opening hours';
    }
    if (location.startsWith(AppRoutes.adminStudioBlocks)) {
      return 'Blocked dates';
    }
    if (location.startsWith(AppRoutes.adminStudioPolicies)) return 'Policies';
    if (location.startsWith(AppRoutes.adminStudioBookingMode)) {
      return 'Booking mode';
    }
    if (location.startsWith(AppRoutes.adminStudioReviews)) return 'Reviews';
    return 'Profile';
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController studio = context.watch<AdminStudioController>();
    if (_isHub) {
      return const AdminPageScaffold(child: AdminStudioHubView());
    }

    return AdminPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: Row(
              children: <Widget>[
                IconButton(
                  tooltip: 'Back to Studio',
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.adminStudio);
                    }
                  },
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Text(
                    _title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (location.startsWith(AppRoutes.adminStudioRooms))
                  AppButton(
                    label: 'Add room',
                    expanded: false,
                    onPressed: studio.studio == null
                        ? null
                        : () => showRoomEditorDialog(context),
                  ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../notifications/notification_bell.dart';
import 'admin_walk_in.dart';
import 'widgets/admin_ui.dart';

class AdminBookingsModuleView extends StatefulWidget {
  const AdminBookingsModuleView({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  @override
  State<AdminBookingsModuleView> createState() =>
      _AdminBookingsModuleViewState();
}

class _AdminBookingsModuleViewState extends State<AdminBookingsModuleView> {
  String _filterFor(String location) {
    if (location.startsWith(AppRoutes.adminBookingsConfirmed)) {
      return 'confirmed';
    }
    if (location.startsWith(AppRoutes.adminBookingsCancelled)) {
      return 'cancelled';
    }
    if (location.startsWith(AppRoutes.adminBookingsAll)) return 'all';
    return 'pending';
  }

  void _openFilter(String filter) {
    final String path = switch (filter) {
      'confirmed' => AppRoutes.adminBookingsConfirmed,
      'cancelled' => AppRoutes.adminBookingsCancelled,
      'all' => AppRoutes.adminBookingsAll,
      _ => AppRoutes.adminBookingsPending,
    };
    if (widget.location != path) {
      context.go(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Bookings',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                AppButton(
                  label: 'Walk-in',
                  expanded: false,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => recordAdminWalkIn(context),
                ),
                const NotificationBell(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppSegmentedControl<String>(
              selected: _filterFor(widget.location),
              onChanged: _openFilter,
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'pending', label: Text('Pending')),
                ButtonSegment<String>(
                  value: 'confirmed',
                  label: Text('Confirmed'),
                ),
                ButtonSegment<String>(
                  value: 'cancelled',
                  label: Text('Cancelled'),
                ),
                ButtonSegment<String>(value: 'all', label: Text('All')),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}

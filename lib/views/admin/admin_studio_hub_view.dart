import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/studio_completeness.dart';
import '../../models/studio_model.dart';
import '../notifications/notification_bell.dart';

class AdminStudioHubView extends StatelessWidget {
  const AdminStudioHubView({super.key});

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioModel? studio = controller.studio;
    final StudioCompleteness completeness = StudioCompleteness.from(
      studio: studio,
      rooms: controller.rooms,
    );

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text('Studio', style: textTheme.headlineSmall)),
            const NotificationBell(),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (studio == null)
          EmptyState(
            title: 'Create your studio',
            message: 'Add the studio profile to start taking bookings.',
            actionLabel: 'Create profile',
            onAction: () => context.go(AppRoutes.adminStudioProfile),
          )
        else ...<Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(studio.name, style: textTheme.titleMedium),
                    ),
                    StatusBadge(status: studio.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Setup ${completeness.percent}%',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: completeness.ratio,
                  minHeight: AppSpacing.xs,
                  color: AppColors.orange,
                  backgroundColor: context.bandar.soft,
                ),
                if (!completeness.isComplete) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    completeness.remaining.first.hint,
                    style: textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _HubGroup(
            title: 'Studio',
            rows: <_HubRowData>[
              _HubRowData(
                icon: Icons.storefront_outlined,
                label: 'Profile',
                value: studio.city,
                path: AppRoutes.adminStudioProfile,
              ),
              _HubRowData(
                icon: Icons.place_outlined,
                label: 'Location',
                value: studio.hasCoordinates ? 'Pinned' : 'Not pinned',
                path: AppRoutes.adminStudioLocation,
              ),
              _HubRowData(
                icon: Icons.photo_outlined,
                label: 'Photos',
                value: '${studio.imageUrls.length}',
                path: AppRoutes.adminStudioPhotos,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _HubGroup(
            title: 'Booking',
            rows: <_HubRowData>[
              _HubRowData(
                icon: Icons.meeting_room_outlined,
                label: 'Rooms & pricing',
                value: controller.rooms.length == 1
                    ? '1 room'
                    : '${controller.rooms.length} rooms',
                path: AppRoutes.adminStudioRooms,
              ),
              _HubRowData(
                icon: Icons.schedule_outlined,
                label: 'Opening hours',
                value: 'Weekly',
                path: AppRoutes.adminStudioSchedule,
              ),
              _HubRowData(
                icon: Icons.event_busy_outlined,
                label: 'Blocked dates',
                value: '${controller.blocks.length}',
                path: AppRoutes.adminStudioBlocks,
              ),
              _HubRowData(
                icon: Icons.policy_outlined,
                label: 'Policies',
                value: '${studio.cancellationHoursNotice}h notice',
                path: AppRoutes.adminStudioPolicies,
              ),
              _HubRowData(
                icon: Icons.flash_on_outlined,
                label: 'Booking mode',
                value: studio.isRequestToBook ? 'Request' : 'Instant',
                path: AppRoutes.adminStudioBookingMode,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _HubGroup(
            title: 'Reputation',
            rows: <_HubRowData>[
              _HubRowData(
                icon: Icons.star_outline,
                label: 'Reviews',
                value: studio.reviewCount == 0
                    ? 'None yet'
                    : studio.averageRating.toStringAsFixed(1),
                path: AppRoutes.adminStudioReviews,
              ),
            ],
          ),
        ],
      ],
      ),
    );
  }
}

class _HubRowData {
  const _HubRowData({
    required this.icon,
    required this.label,
    required this.value,
    required this.path,
  });

  final IconData icon;
  final String label;
  final String value;
  final String path;
}

class _HubGroup extends StatelessWidget {
  const _HubGroup({required this.title, required this.rows});

  final String title;
  final List<_HubRowData> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              for (int i = 0; i < rows.length; i++) ...<Widget>[
                if (i > 0) const Divider(height: 1),
                Material(
                  color: AppColors.transparent,
                  child: Semantics(
                    button: true,
                    label: '${rows[i].label}, ${rows[i].value}',
                    child: InkWell(
                      onTap: () => context.push(rows[i].path),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.touchTarget,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(rows[i].icon),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(child: Text(rows[i].label)),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: AppSpacing.tableColLg,
                                ),
                                child: Text(
                                  rows[i].value,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

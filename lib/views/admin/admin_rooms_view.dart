import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/studio_policy_copy.dart';
import '../../models/booking_model.dart';
import '../../models/room_model.dart';
import '../../models/studio_model.dart';
import 'admin_studio_save.dart';
import 'widgets/admin_studio_save_bar.dart';
import 'widgets/admin_ui.dart';
import 'widgets/room_editor_dialog.dart';

class AdminRoomsView extends StatefulWidget {
  const AdminRoomsView({super.key, this.onNeedProfile});

  /// Kept so hot reload can update an already running session.
  final VoidCallback? onNeedProfile;

  @override
  State<AdminRoomsView> createState() => _AdminRoomsViewState();
}

class _AdminRoomsViewState extends State<AdminRoomsView> {
  RangeValues? _peakRange;
  int? _peakPercent;
  int? _offPeakPercent;

  void _hydrate(StudioModel studio) {
    final double peakStart = studio.peakStartHour.clamp(0, 24).toDouble();
    final double peakEnd = studio.peakEndHour.clamp(0, 24).toDouble();
    _peakRange ??= RangeValues(
      peakStart,
      peakEnd <= peakStart ? (peakStart + 1).clamp(0, 24).toDouble() : peakEnd,
    );
    _peakPercent ??= StudioPolicyCopy.percentFromMultiplier(
      studio.peakMultiplier,
    );
    _offPeakPercent ??= StudioPolicyCopy.percentFromMultiplier(
      studio.offPeakMultiplier,
    );
  }

  bool _pricingDirty(StudioModel studio) {
    final RangeValues? range = _peakRange;
    if (range == null || _peakPercent == null || _offPeakPercent == null) {
      return false;
    }
    return range.start.round() != studio.peakStartHour ||
        range.end.round() != studio.peakEndHour ||
        _peakPercent !=
            StudioPolicyCopy.percentFromMultiplier(studio.peakMultiplier) ||
        _offPeakPercent !=
            StudioPolicyCopy.percentFromMultiplier(studio.offPeakMultiplier);
  }

  Future<void> _savePricing(AdminStudioController controller) async {
    final RangeValues range = _peakRange!;
    if (range.end.round() <= range.start.round()) {
      ToastService.warning(context, 'Peak end must be after peak start.');
      return;
    }
    final bool ok = await saveAdminStudioFields(
      controller,
      peakStartHour: range.start.round(),
      peakEndHour: range.end.round(),
      peakMultiplier: StudioPolicyCopy.multiplierFromPercent(_peakPercent!),
      offPeakMultiplier: StudioPolicyCopy.multiplierFromPercent(
        _offPeakPercent!,
      ),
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
  }

  int _activeBookings(List<BookingModel> bookings, String roomId) {
    return bookings
        .where(
          (BookingModel booking) =>
              booking.roomId == roomId && booking.occupiesSlot,
        )
        .length;
  }

  Future<void> _deleteRoom(
    AdminStudioController controller,
    RoomModel room,
    int activeCount,
  ) async {
    final bool confirmed = await DialogService.destructiveConfirm(
      context: context,
      title: 'Delete room',
      message: 'Delete ${room.name}? This cannot be undone.',
      confirmLabel: 'Delete',
      impact: activeCount == 0
          ? 'Turn the room off instead if you only want to hide it.'
          : 'Deleting ${room.name} is blocked while $activeCount active booking${activeCount == 1 ? '' : 's'} still use it.',
      typeToConfirm: 'DELETE',
    );
    if (!confirmed || !mounted) return;
    await controller.deleteRoom(room.id);
    if (!mounted) return;
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: controller.errorMessage == null
            ? ToastKind.success
            : ToastKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final AdminBookingController bookings = context
        .watch<AdminBookingController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioModel? studio = controller.studio;

    if (studio == null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const AdminEmptyNote(
              'Create your studio profile before adding rooms.',
            ),
            AppButton(
              label: 'Studio Profile',
              variant: AppButtonVariant.text,
              expanded: false,
              onPressed:
                  widget.onNeedProfile ??
                  () => context.go(AppRoutes.adminStudioProfile),
            ),
          ],
        ),
      );
    }

    _hydrate(studio);
    final RangeValues range = _peakRange!;
    final int peakPercent = _peakPercent!;
    final int offPeakPercent = _offPeakPercent!;

    return UnsavedChangesGuard(
      isDirty: _pricingDirty(studio),
      child: Column(
        children: <Widget>[
          Expanded(
            child: controller.isLoading && controller.rooms.isEmpty
                ? const SkeletonList()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    children: <Widget>[
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text('Peak pricing', style: textTheme.titleSmall),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Peak ${range.start.round()}:00–${range.end.round()}:00',
                              style: textTheme.bodyMedium,
                            ),
                            RangeSlider(
                              values: range,
                              min: 0,
                              max: 24,
                              divisions: 24,
                              labels: RangeLabels(
                                '${range.start.round()}:00',
                                '${range.end.round()}:00',
                              ),
                              onChanged: (RangeValues value) {
                                setState(() => _peakRange = value);
                              },
                            ),
                            _PercentStepper(
                              label: 'Peak adjustment',
                              percent: peakPercent,
                              onChanged: (int value) {
                                setState(() => _peakPercent = value);
                              },
                            ),
                            _PercentStepper(
                              label: 'Off-peak adjustment',
                              percent: offPeakPercent,
                              onChanged: (int value) {
                                setState(() => _offPeakPercent = value);
                              },
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            for (final RoomModel room in controller.rooms)
                              Text(
                                '${room.name}: ${DateTimeUtils.formatMoney(room.hourlyRate * StudioPolicyCopy.multiplierFromPercent(offPeakPercent))} off-peak · ${DateTimeUtils.formatMoney(room.hourlyRate * StudioPolicyCopy.multiplierFromPercent(peakPercent))} peak',
                                style: textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (controller.rooms.isEmpty)
                        const EmptyState(
                          title: 'No rooms yet',
                          message: 'Add a room to start taking bookings.',
                          icon: Icons.meeting_room_outlined,
                        )
                      else
                        for (final RoomModel room in controller.rooms) ...<Widget>[
                          AppCard(
                            onTap: () =>
                                showRoomEditorDialog(context, room: room),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        room.name,
                                        style: textTheme.titleSmall,
                                      ),
                                    ),
                                    Switch(
                                      value: room.isActive,
                                      onChanged: (bool value) {
                                        controller.setRoomActive(
                                          roomId: room.id,
                                          isActive: value,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                Text(
                                  'Capacity ${room.capacity} · ${DateTimeUtils.formatMoney(room.hourlyRate)}/hr',
                                  style: textTheme.bodyMedium,
                                ),
                                Text(
                                  room.isActive ? 'Active' : 'Inactive',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: room.isActive
                                        ? AppColors.success
                                        : context.bandar.muted,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: <Widget>[
                                    AppButton(
                                      label: 'Edit',
                                      variant: AppButtonVariant.secondary,
                                      expanded: false,
                                      onPressed: () => showRoomEditorDialog(
                                        context,
                                        room: room,
                                      ),
                                    ),
                                    const Spacer(),
                                    AppButton(
                                      label: 'Delete',
                                      variant: AppButtonVariant.text,
                                      expanded: false,
                                      onPressed: () => _deleteRoom(
                                        controller,
                                        room,
                                        _activeBookings(
                                          bookings.bookings,
                                          room.id,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                    ],
                  ),
          ),
          AdminStudioSaveBar(
            visible: _pricingDirty(studio),
            saving: controller.isSubmitting,
            label: 'Save pricing',
            onSave: () => _savePricing(controller),
          ),
        ],
      ),
    );
  }
}

class _PercentStepper extends StatelessWidget {
  const _PercentStepper({
    required this.label,
    required this.percent,
    required this.onChanged,
  });

  final String label;
  final int percent;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(child: Text(label)),
        IconButton(
          tooltip: 'Decrease',
          onPressed: percent <= -50 ? null : () => onChanged(percent - 5),
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text('${percent >= 0 ? '+' : ''}$percent%'),
        IconButton(
          tooltip: 'Increase',
          onPressed: percent >= 400 ? null : () => onChanged(percent + 5),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

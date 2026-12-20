import 'package:flutter/material.dart';

import '../../../controllers/musician/studio_booking_grid_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../models/room_model.dart';

class BookingSlotGrid extends StatelessWidget {
  const BookingSlotGrid({super.key, required this.controller});

  final StudioBookingGridController controller;

  static const double _timeColWidth = AppSpacing.slotTimeCol;
  static const double _roomColWidth = AppSpacing.slotRoomCol;
  static const double _rowHeight = AppSpacing.slotRowHeight;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<RoomModel> rooms = controller.rooms;
    final List<int> hours = controller.slotHours;

    if (rooms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          'This studio has no active rooms yet.',
          style: textTheme.bodyMedium,
        ),
      );
    }

    if (hours.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          'No open hours on this date. Pick another day.',
          style: textTheme.bodyMedium,
        ),
      );
    }

    final bool anyFree = rooms.any(
      (RoomModel room) => hours.any((int hour) {
        final SlotCellState? state = controller.cellStates[room.id]?[hour];
        return state == SlotCellState.available ||
            state == SlotCellState.selected;
      }),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!anyFree)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              'No free slots on this date. Try another day.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.orangeHot),
            ),
          ),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: const [
            _LegendDot(label: 'Free', color: AppColors.orange),
            _LegendDot(label: 'Pending', color: AppColors.warning),
            _LegendDot(label: 'Booked', color: AppColors.danger),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: _timeColWidth + rooms.length * _roomColWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: _timeColWidth,
                      child: Text('Time', style: textTheme.titleSmall),
                    ),
                    ...rooms.map(
                      (RoomModel room) => SizedBox(
                        width: _roomColWidth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xxs,
                          ),
                          child: Column(
                            children: [
                              Text(
                                room.name,
                                style: textTheme.titleSmall,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                DateTimeUtils.formatMoney(room.hourlyRate),
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.orangeHot,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ..._groupedRows(context, hours, rooms),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _groupedRows(
    BuildContext context,
    List<int> hours,
    List<RoomModel> rooms,
  ) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Widget> widgets = <Widget>[];
    String? currentGroup;

    for (final int hour in hours) {
      final String group = hour < 12
          ? 'Morning'
          : hour < 17
          ? 'Afternoon'
          : 'Evening';
      if (group != currentGroup) {
        currentGroup = group;
        widgets.add(
          Container(
            width: _timeColWidth + rooms.length * _roomColWidth,
            margin: const EdgeInsets.only(
              bottom: AppSpacing.xs,
              top: AppSpacing.sm,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            color: context.bandar.canvas.withValues(alpha: 0),
            child: Text(group, style: textTheme.labelMedium),
          ),
        );
      }

      widgets.add(
        SizedBox(
          height: _rowHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _timeColWidth,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${_hourLabel(hour)} → ${_hourLabel(hour + 1)}',
                    style: textTheme.labelMedium,
                  ),
                ),
              ),
              ...rooms.map((RoomModel room) {
                final SlotCellState state =
                    controller.cellStates[room.id]?[hour] ??
                    SlotCellState.closed;
                return SizedBox(
                  width: _roomColWidth,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    child: _SlotCell(
                      state: state,
                      onTap: () =>
                          controller.tapSlot(roomId: room.id, hour: hour),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    }
    return widgets;
  }

  String _hourLabel(int hour) {
    final int normalized = hour % 24;
    final TimeOfDay tod = TimeOfDay(hour: normalized, minute: 0);
    final int h12 = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
    final String period = tod.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h12 $period';
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSpacing.xs,
          height: AppSpacing.xs,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({required this.state, required this.onTap});

  final SlotCellState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    final bool enabled =
        state == SlotCellState.available || state == SlotCellState.selected;
    final Color bg;
    final Color fg;
    final Color border;
    final String label;
    switch (state) {
      case SlotCellState.selected:
        bg = AppColors.orange;
        fg = AppColors.textOnOrange;
        border = AppColors.orangeHot;
        label = 'Selected';
      case SlotCellState.booked:
        bg = colors.soft;
        fg = colors.muted;
        border = colors.border;
        label = 'Booked';
      case SlotCellState.pending:
        bg = AppColors.warning.withValues(alpha: 0.22);
        fg = AppColors.warning;
        border = AppColors.warning;
        label = 'Pending';
      case SlotCellState.closed:
        bg = colors.canvas.withValues(alpha: context.isDark ? 0.45 : 0.55);
        fg = colors.muted.withValues(alpha: 0.75);
        border = colors.border;
        label = 'Closed';
      case SlotCellState.available:
        bg = colors.elevated;
        fg = colors.ink;
        border = colors.border;
        label = 'Free';
    }

    return Semantics(
      button: enabled,
      selected: state == SlotCellState.selected,
      label: label,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(
                color: border,
                width: state == SlotCellState.selected
                    ? AppSpacing.indicator
                    : AppSpacing.hairline,
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight:
                      state == SlotCellState.available ||
                          state == SlotCellState.selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

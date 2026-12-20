import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/studio_booking_grid_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/booking_model.dart';
import '../../models/equipment_addon_model.dart';
import '../../models/room_model.dart';
import '../../models/user_model.dart';
import '../shell/app_page_scaffold.dart';

/// Full-screen booking stepper: room → date/time → add-ons → review → confirm.
class BookSessionView extends StatefulWidget {
  const BookSessionView({
    super.key,
    required this.studioId,
    required this.roomId,
  });

  final String studioId;
  final String roomId;

  @override
  State<BookSessionView> createState() => _BookSessionViewState();
}

class _BookSessionViewState extends State<BookSessionView> {
  late final StudioBookingGridController _grid;
  late final TextEditingController _bandmates;
  late DateTime _month;
  int _step = 0;

  String? get _preferredRoomId {
    final String id = widget.roomId.trim();
    if (id.isEmpty || id == 'any') return null;
    return id;
  }

  @override
  void initState() {
    super.initState();
    _grid = StudioBookingGridController()
      ..load(widget.studioId, preferredRoomId: _preferredRoomId);
    _bandmates = TextEditingController();
    _month = DateTime(DateTime.now().year, DateTime.now().month);
  }

  @override
  void dispose() {
    _bandmates.dispose();
    _grid.dispose();
    super.dispose();
  }

  bool get _requestMode => _grid.studio?.isRequestToBook == true;

  bool get _canAdvance {
    switch (_step) {
      case 0:
        return _grid.selectedRoom != null;
      case 1:
        return _grid.selection.isNotEmpty;
      default:
        return true;
    }
  }

  Future<void> _confirm() async {
    final UserModel? user = context.read<AuthController>().currentUser;
    if (user == null) return;
    _grid.setBandmates(_bandmates.text.split(','));
    await AppHaptics.confirm();
    final BookingModel? hold = await _grid.createHold(user);
    if (!mounted) return;
    if (hold == null) {
      final String? error = _grid.errorMessage;
      if (error != null) {
        ToastService.show(context, error, kind: ToastKind.error);
      }
      return;
    }
    if (hold.status == BookingStatus.requested) {
      context.go(AppRoutes.confirmPath(hold.id));
      return;
    }
    context.go(AppRoutes.paymentPath(hold.id));
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<StudioBookingGridController>.value(
      value: _grid,
      child: AppPageScaffold(
        child: Consumer<StudioBookingGridController>(
          builder: (context, grid, _) {
            if (grid.isLoading && grid.studio == null) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingSkeleton(lines: 6),
              );
            }
            if (grid.studio == null) {
              return ErrorState(
                title: 'Cannot book',
                message: grid.errorMessage ?? 'This studio is unavailable.',
                onRetry: () => grid.load(
                  widget.studioId,
                  preferredRoomId: _preferredRoomId,
                ),
              );
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageGutter,
                    AppSpacing.sm,
                    AppSpacing.pageGutter,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      AppBackHeader(
                        title: 'Book ${grid.studio!.name}',
                        onBack: () => context.pop(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppStepper(
                        steps: const <String>[
                          'Room',
                          'Time',
                          'Extras',
                          'Review',
                        ],
                        currentIndex: _step,
                      ),
                    ],
                  ),
                ),
                if (grid.isRefreshingSlots)
                  const LinearProgressIndicator(
                    minHeight: AppSpacing.indicator,
                    color: AppColors.orange,
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.pageGutter),
                    children: [
                      if (_step == 0) ..._roomStep(grid),
                      if (_step == 1) ..._timeStep(grid),
                      if (_step == 2) ..._extrasStep(grid),
                      if (_step == 3) ..._reviewStep(grid),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageGutter,
                    AppSpacing.sm,
                    AppSpacing.pageGutter,
                    AppSpacing.lg,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: _step == 0 ? 'Cancel' : 'Back',
                          variant: AppButtonVariant.secondary,
                          onPressed: () {
                            if (_step == 0) {
                              context.pop();
                            } else {
                              setState(() => _step -= 1);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppButton(
                          label: _step == 3
                              ? (_requestMode ? 'Send request' : 'Confirm')
                              : 'Next',
                          isLoading: grid.isSubmitting,
                          onPressed: !_canAdvance || grid.isSubmitting
                              ? null
                              : () {
                                  if (_step == 2) {
                                    grid.setBandmates(
                                      _bandmates.text.split(','),
                                    );
                                  }
                                  if (_step < 3) {
                                    setState(() => _step += 1);
                                  } else {
                                    _confirm();
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _roomStep(StudioBookingGridController grid) {
    return <Widget>[
      Text(
        'Choose one room for this session.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.md),
      ...grid.rooms.map((RoomModel room) {
        final bool selected = grid.selectedRoom?.id == room.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: SectionCard(
            onTap: () => grid.selectRoom(room.id),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? AppColors.orange : context.bandar.muted,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Capacity ${room.capacity} · ${DateTimeUtils.formatMoney(room.hourlyRate)}/hr',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    ];
  }

  List<Widget> _timeStep(StudioBookingGridController grid) {
    final String? roomId = grid.selectedRoom?.id;
    final DateTime now = DateTime.now();
    return <Widget>[
      Text(
        'Pick a date, then tap consecutive free hours.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.md),
      Row(
        children: [
          IconButton(
            onPressed: () {
              setState(() {
                _month = DateTime(_month.year, _month.month - 1);
              });
            },
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: AppCalendar(
              month: _month,
              selected: grid.selectedDate,
              firstDate: DateTime(now.year, now.month, now.day),
              lastDate: now.add(const Duration(days: 365)),
              onSelect: (DateTime date) async {
                setState(() => _month = DateTime(date.year, date.month));
                await grid.setDate(date);
              },
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _month = DateTime(_month.year, _month.month + 1);
              });
            },
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      if (roomId == null)
        Text(
          'Choose a room first.',
          style: Theme.of(context).textTheme.bodySmall,
        )
      else
        TimeSlotPicker(
          hours: grid.slotHours,
          stateOf: (int hour) => _slotState(grid.cellStates[roomId]?[hour]),
          onSelect: (int hour) => grid.tapSlot(roomId: roomId, hour: hour),
        ),
      if (grid.infoMessage != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(
          grid.infoMessage!,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.orangeHot),
        ),
      ],
      if (grid.selection.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          '${grid.selection.durationHours} hr · ${DateTimeUtils.formatMoney(grid.total)}',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: AppColors.orangeHot),
        ),
      ],
    ];
  }

  List<Widget> _extrasStep(StudioBookingGridController grid) {
    final List<EquipmentAddonModel> addons =
        grid.selectedRoom?.equipmentAddons ?? const <EquipmentAddonModel>[];
    return <Widget>[
      Text('Equipment add-ons', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      if (addons.isEmpty)
        Text(
          'This room has no add-ons.',
          style: Theme.of(context).textTheme.bodySmall,
        )
      else
        ...addons.map((EquipmentAddonModel addon) {
          final bool selected = grid.selectedAddonIds.contains(addon.id);
          return CheckboxListTile(
            value: selected,
            onChanged: (_) => grid.toggleAddon(addon.id),
            activeColor: AppColors.orange,
            title: Text(addon.name),
            subtitle: Text(DateTimeUtils.formatMoney(addon.fee)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          );
        }),
      const SizedBox(height: AppSpacing.lg),
      Text('Bandmates', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.xs),
      Text(
        'Split is informational. One musician still pays the studio.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.sm),
      TextField(
        controller: _bandmates,
        decoration: const InputDecoration(labelText: 'Names, comma separated'),
      ),
      const SizedBox(height: AppSpacing.sm),
      Row(
        children: [
          const Text('Split between'),
          const Spacer(),
          IconButton(
            onPressed: () => grid.setSplitCount(grid.splitCount - 1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${grid.splitCount}'),
          IconButton(
            onPressed: () => grid.setSplitCount(grid.splitCount + 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    ];
  }

  List<Widget> _reviewStep(StudioBookingGridController grid) {
    final DateTime? start = grid.selectedStartAt;
    final double share = grid.splitCount <= 1
        ? grid.total
        : grid.total / grid.splitCount;
    return <Widget>[
      Text(
        _requestMode
            ? 'The studio has ${BookingEngineConstants.requestTtlLabel} to accept. Payment starts only after they accept.'
            : 'A ${BookingEngineConstants.holdTtlLabel} hold starts when you confirm.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.md),
      AppKeyValue(label: 'Studio', value: grid.studio?.name ?? '—'),
      const AppHairline(),
      AppKeyValue(label: 'Room', value: grid.selectedRoom?.name ?? '—'),
      const AppHairline(),
      AppKeyValue(
        label: 'When',
        value: start == null
            ? '—'
            : '${DateTimeUtils.formatStudioDate(start, timeZone: grid.studio?.timezone)} · ${DateTimeUtils.formatStudioTime(start, timeZone: grid.studio?.timezone)}',
      ),
      const AppHairline(),
      AppKeyValue(
        label: 'Duration',
        value: '${grid.selection.durationHours} hr',
      ),
      const AppHairline(),
      AppKeyValue(
        label: 'Add-ons',
        value: grid.selectedAddons.isEmpty
            ? 'None'
            : grid.selectedAddons.map((addon) => addon.name).join(', '),
      ),
      const AppHairline(),
      AppKeyValue(
        label: 'Bandmates',
        value: grid.bandmates.isEmpty ? 'None' : grid.bandmates.join(', '),
      ),
      if (grid.splitCount > 1) ...[
        const AppHairline(),
        AppKeyValue(
          label: 'Each pays',
          value: DateTimeUtils.formatMoney(share),
        ),
      ],
      const SizedBox(height: AppSpacing.md),
      Text(
        grid.studio?.cancellationPolicy.isNotEmpty == true
            ? grid.studio!.cancellationPolicy
            : 'Review the studio cancellation policy before confirming.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      Text(
        '${grid.studio?.cancellationHoursNotice ?? 24}h notice · ${(grid.studio?.refundPercent ?? 0).toStringAsFixed(0)}% refund',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.md),
      AppKeyValue(
        label: 'Total',
        value: DateTimeUtils.formatMoney(grid.total),
        emphasize: true,
      ),
    ];
  }

  TimeSlotState _slotState(SlotCellState? state) {
    return switch (state) {
      SlotCellState.selected => TimeSlotState.selected,
      SlotCellState.pending => TimeSlotState.pending,
      SlotCellState.booked => TimeSlotState.booked,
      SlotCellState.closed => TimeSlotState.closed,
      _ => TimeSlotState.available,
    };
  }
}

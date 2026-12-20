import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../controllers/musician/payment_controller.dart';
import '../../../controllers/musician/studio_booking_grid_controller.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_ui.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../models/booking_model.dart';
import '../../../models/equipment_addon_model.dart';
import '../../../models/room_model.dart';
import '../../../models/user_model.dart';
import 'booking_submitted_dialog.dart';
import 'online_payment_form.dart';

Future<void> showBookingCheckoutSheet({
  required BuildContext context,
  required StudioBookingGridController gridController,
}) {
  return showAppBottomSheet<void>(
    context: context,
    builder: (BuildContext sheetContext) {
      return BookingCheckoutSheet(
        gridController: gridController,
        hostContext: context,
      );
    },
  );
}

class BookingCheckoutSheet extends StatefulWidget {
  const BookingCheckoutSheet({
    super.key,
    required this.gridController,
    required this.hostContext,
  });

  final StudioBookingGridController gridController;
  final BuildContext hostContext;

  @override
  State<BookingCheckoutSheet> createState() => _BookingCheckoutSheetState();
}

class _BookingCheckoutSheetState extends State<BookingCheckoutSheet> {
  int _step = 1;
  BookingModel? _hold;
  late final PaymentController _paymentController;
  late final TextEditingController _bandmates;
  Timer? _timer;
  Duration _remaining = BookingEngineConstants.holdTtl;

  bool get _requestMode =>
      widget.gridController.studio?.isRequestToBook == true;

  int get _lastStep => _hold == null ? 4 : (_requestMode ? 4 : 5);

  @override
  void initState() {
    super.initState();
    _paymentController = PaymentController();
    _bandmates = TextEditingController(
      text: widget.gridController.bandmates.join(', '),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _paymentController.dispose();
    _bandmates.dispose();
    super.dispose();
  }

  void _startTimer(BookingModel booking) {
    _timer?.cancel();
    final DateTime? expires = booking.holdExpiresAt;
    void tick() {
      if (expires == null) {
        _remaining = Duration.zero;
      } else {
        final Duration left = expires.difference(DateTime.now());
        _remaining = left.isNegative ? Duration.zero : left;
      }
      if (mounted) setState(() {});
      if (_remaining == Duration.zero) {
        _timer?.cancel();
      }
    }

    tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> _confirm() async {
    final UserModel? user = context.read<AuthController>().currentUser;
    if (user == null) return;

    widget.gridController.setBandmates(_bandmates.text.split(','));
    await AppHaptics.confirm();
    final BookingModel? hold = await widget.gridController.createHold(user);
    if (!mounted) return;
    if (hold == null) {
      final String? error = widget.gridController.errorMessage;
      if (error != null) {
        showAppToast(context, error, kind: ToastKind.error);
      }
      return;
    }

    _hold = hold;
    if (hold.status == BookingStatus.requested) {
      Navigator.of(context).pop();
      final BuildContext host = widget.hostContext;
      if (!host.mounted) return;
      showAppToast(
        host,
        'Request sent. ${hold.studioName} has ${BookingEngineConstants.requestTtlLabel} to accept.',
        kind: ToastKind.success,
      );
      host.go(AppRoutes.musicianBookings);
      return;
    }

    await _paymentController.load(hold.id);
    _startTimer(hold);
    setState(() => _step = 5);
  }

  Future<void> _submitProof() async {
    final bool ok = await _paymentController.submitProof();
    if (!mounted) return;
    final String? message =
        _paymentController.infoMessage ?? _paymentController.errorMessage;
    if (message != null) {
      showAppToast(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
    if (ok && _hold != null) {
      Navigator.of(context).pop();
      final BuildContext host = widget.hostContext;
      if (!host.mounted) return;
      await showBookingSubmittedDialog(host);
      if (!host.mounted) return;
      host.go(AppRoutes.musicianHome);
      await widget.gridController.setDate(widget.gridController.selectedDate);
    } else if (!ok &&
        _paymentController.booking?.status == BookingStatus.expired) {
      Navigator.of(context).pop();
      await widget.gridController.setDate(widget.gridController.selectedDate);
    }
  }

  String _formatRemaining(Duration value) {
    final int m = value.inMinutes;
    final int s = value.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String get _title {
    switch (_step) {
      case 1:
        return 'Room';
      case 2:
        return 'Date and time';
      case 3:
        return 'Add-ons';
      case 4:
        return 'Review';
      default:
        return 'Payment';
    }
  }

  @override
  Widget build(BuildContext context) {
    final StudioBookingGridController grid = widget.gridController;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[grid, _paymentController]),
          builder: (BuildContext context, _) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.86,
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: AppSpacing.sheetHandleWidth,
                    height: AppSpacing.sheetHandleHeight,
                    decoration: BoxDecoration(
                      color: context.bandar.border,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(_title, style: textTheme.headlineSmall),
                        ),
                        if (_step == 5)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.pillPadH,
                              vertical: AppSpacing.pillPadV,
                            ),
                            decoration: BoxDecoration(
                              color: context.bandar.accentSoft,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusXs,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.timer_outlined,
                                  size: AppSpacing.iconSm,
                                  color: AppColors.orangeHot,
                                ),
                                const SizedBox(width: AppSpacing.xxs),
                                Text(
                                  _formatRemaining(_remaining),
                                  style: textTheme.labelLarge?.copyWith(
                                    color: AppColors.orangeHot,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  LinearProgressIndicator(
                    value: _step / _lastStep,
                    backgroundColor: context.bandar.soft,
                    color: AppColors.orange,
                    minHeight: AppSpacing.indicator,
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        if (_step == 1) ..._buildRoom(grid, textTheme),
                        if (_step == 2) ..._buildWhen(grid, textTheme),
                        if (_step == 3) ..._buildAddons(grid, textTheme),
                        if (_step == 4) ..._buildReview(grid, textTheme),
                        if (_step == 5) ..._buildPayment(grid, textTheme),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: _buildActions(grid),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildActions(StudioBookingGridController grid) {
    if (_step == 5) {
      return Row(
        children: [
          Expanded(
            child: SecondaryButton(
              label: 'Close',
              onPressed: _paymentController.isSubmitting
                  ? null
                  : () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: PrimaryButton(
              label: _paymentController.proofStepVisible
                  ? 'Submit proof'
                  : 'Pay Now',
              isLoading: _paymentController.isSubmitting,
              onPressed: _paymentController.isSubmitting
                  ? null
                  : _paymentController.proofStepVisible
                  ? _submitProof
                  : _paymentController.beginProofStep,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: SecondaryButton(
            label: _step == 1 ? 'Cancel' : 'Back',
            onPressed: () {
              if (_step == 1) {
                Navigator.pop(context);
              } else {
                setState(() => _step -= 1);
              }
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: PrimaryButton(
            label: _step == 4
                ? (_requestMode ? 'Send request' : 'Confirm')
                : 'Next',
            isLoading: grid.isSubmitting,
            onPressed: grid.isSubmitting
                ? null
                : () {
                    if (_step == 3) {
                      grid.setBandmates(_bandmates.text.split(','));
                    }
                    if (_step < 4) {
                      setState(() => _step += 1);
                    } else {
                      _confirm();
                    }
                  },
          ),
        ),
      ],
    );
  }

  List<Widget> _buildRoom(
    StudioBookingGridController grid,
    TextTheme textTheme,
  ) {
    return <Widget>[
      Text('Confirm the room for this session.', style: textTheme.bodySmall),
      const SizedBox(height: AppSpacing.lg),
      _kv(textTheme, 'Studio', grid.studio?.name ?? '—'),
      _kv(textTheme, 'Room', grid.selectedRoom?.name ?? '—'),
      _kv(
        textTheme,
        'Rate',
        grid.selectedRoom == null
            ? '—'
            : grid.selectedStartAt == null
            ? '${DateTimeUtils.formatMoney(grid.selectedRoom!.hourlyRate)}/hr'
            : DateTimeUtils.formatMoney(grid.roomCharge),
      ),
    ];
  }

  List<Widget> _buildWhen(
    StudioBookingGridController grid,
    TextTheme textTheme,
  ) {
    final DateTime? start = grid.selectedStartAt;
    return <Widget>[
      Text(
        'These hours come from the live availability calendar.',
        style: textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.lg),
      _kv(
        textTheme,
        'Date',
        start == null
            ? '—'
            : DateTimeUtils.formatStudioDate(
                start,
                timeZone: grid.studio?.timezone,
              ),
      ),
      _kv(
        textTheme,
        'Time',
        start == null
            ? '—'
            : '${DateTimeUtils.formatStudioTime(start, timeZone: grid.studio?.timezone)} → ${DateTimeUtils.formatStudioTime(start.add(Duration(hours: grid.selection.durationHours)), timeZone: grid.studio?.timezone)}',
      ),
      _kv(textTheme, 'Duration', '${grid.selection.durationHours} hr'),
    ];
  }

  List<Widget> _buildAddons(
    StudioBookingGridController grid,
    TextTheme textTheme,
  ) {
    final RoomModel? room = grid.selectedRoom;
    final List<EquipmentAddonModel> addons =
        room?.equipmentAddons ?? const <EquipmentAddonModel>[];
    return <Widget>[
      Text('Equipment add-ons', style: textTheme.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      if (addons.isEmpty)
        Text('This room has no add-ons.', style: textTheme.bodySmall)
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
      Text('Bandmates', style: textTheme.titleMedium),
      const SizedBox(height: AppSpacing.xs),
      Text(
        'Split is informational. One musician still pays the studio.',
        style: textTheme.bodySmall,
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

  List<Widget> _buildReview(
    StudioBookingGridController grid,
    TextTheme textTheme,
  ) {
    final DateTime? start = grid.selectedStartAt;
    final double share = grid.splitCount <= 1
        ? grid.total
        : grid.total / grid.splitCount;
    return <Widget>[
      Text(
        _requestMode
            ? 'The studio has ${BookingEngineConstants.requestTtlLabel} to accept. Payment starts only after they accept.'
            : 'A ${BookingEngineConstants.holdTtlLabel} hold starts when you confirm.',
        style: textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.lg),
      _kv(textTheme, 'Studio', grid.studio?.name ?? '—'),
      _kv(textTheme, 'Room', grid.selectedRoom?.name ?? '—'),
      _kv(
        textTheme,
        'When',
        start == null
            ? '—'
            : '${DateTimeUtils.formatStudioDate(start, timeZone: grid.studio?.timezone)} · ${DateTimeUtils.formatStudioTime(start, timeZone: grid.studio?.timezone)}',
      ),
      _kv(
        textTheme,
        'Add-ons',
        grid.selectedAddons.isEmpty
            ? 'None'
            : grid.selectedAddons.map((a) => a.name).join(', '),
      ),
      _kv(
        textTheme,
        'Bandmates',
        grid.bandmates.isEmpty ? 'None' : grid.bandmates.join(', '),
      ),
      if (grid.splitCount > 1)
        _kv(textTheme, 'Each pays', DateTimeUtils.formatMoney(share)),
      const SizedBox(height: AppSpacing.sm),
      Text(
        grid.studio?.cancellationPolicy.isNotEmpty == true
            ? grid.studio!.cancellationPolicy
            : 'Review the studio cancellation policy before confirming.',
        style: textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.md),
      Row(
        children: [
          Text('Total', style: textTheme.bodyMedium),
          const Spacer(),
          Text(
            DateTimeUtils.formatMoney(grid.total),
            style: textTheme.titleLarge?.copyWith(color: AppColors.orangeHot),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildPayment(
    StudioBookingGridController grid,
    TextTheme textTheme,
  ) {
    return <Widget>[
      Text(
        DateTimeUtils.formatMoney(_hold?.total ?? grid.total),
        style: textTheme.headlineSmall?.copyWith(color: AppColors.orangeHot),
      ),
      const SizedBox(height: AppSpacing.lg),
      if (_hold != null)
        OnlinePaymentForm(controller: _paymentController, booking: _hold!),
      if (_paymentController.errorMessage != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(
          _paymentController.errorMessage!,
          style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
        ),
      ],
    ];
  }

  Widget _kv(TextTheme textTheme, String key, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppSpacing.logoAuth,
            child: Text(key, style: textTheme.bodySmall),
          ),
          Expanded(child: Text(value, style: textTheme.titleSmall)),
        ],
      ),
    );
  }
}

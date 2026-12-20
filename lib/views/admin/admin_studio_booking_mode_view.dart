import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/design_system/design_system.dart';
import '../../models/studio_model.dart';
import 'widgets/admin_studio_save_bar.dart';

class AdminStudioBookingModeView extends StatefulWidget {
  const AdminStudioBookingModeView({super.key});

  @override
  State<AdminStudioBookingModeView> createState() =>
      _AdminStudioBookingModeViewState();
}

class _AdminStudioBookingModeViewState extends State<AdminStudioBookingModeView> {
  String? _mode;

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final StudioModel? studio = controller.studio;
    if (studio == null) {
      return const EmptyState(
        title: 'Studio profile needed',
        message: 'Create the studio profile before choosing a booking mode.',
      );
    }
    final String mode = _mode ?? studio.bookingMode;
    final bool dirty = mode != studio.bookingMode;

    return UnsavedChangesGuard(
      isDirty: dirty,
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                _ModeCard(
                  title: 'Instant book',
                  message:
                      'Musicians can pay right after they choose a time. The slot is held while they pay.',
                  selected: mode == BookingMode.instant,
                  onTap: () => setState(() => _mode = BookingMode.instant),
                ),
                const SizedBox(height: AppSpacing.md),
                _ModeCard(
                  title: 'Request to book',
                  message:
                      'You accept each request before the musician pays. Use this when you want to review every session.',
                  selected: mode == BookingMode.request,
                  onTap: () => setState(() => _mode = BookingMode.request),
                ),
              ],
            ),
          ),
          AdminStudioSaveBar(
            visible: dirty,
            saving: controller.isSubmitting,
            onSave: () async {
              final bool ok = await controller.setInstantBook(
                mode == BookingMode.instant,
              );
              if (!context.mounted) return;
              final String? message =
                  controller.infoMessage ?? controller.errorMessage;
              if (message != null) {
                ToastService.show(
                  context,
                  message,
                  kind: ok ? ToastKind.success : ToastKind.error,
                );
              }
              if (ok) setState(() => _mode = null);
            },
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.message,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String message;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? AppColors.orange : context.bandar.muted,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(message, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

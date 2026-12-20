import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/studio_policy_copy.dart';
import '../../models/studio_model.dart';
import 'admin_studio_save.dart';
import 'widgets/admin_studio_save_bar.dart';

class AdminStudioPoliciesView extends StatefulWidget {
  const AdminStudioPoliciesView({super.key});

  @override
  State<AdminStudioPoliciesView> createState() =>
      _AdminStudioPoliciesViewState();
}

class _AdminStudioPoliciesViewState extends State<AdminStudioPoliciesView> {
  final TextEditingController _policy = TextEditingController();
  int _noticeHours = 24;
  double _refundPercent = 0;
  bool _hydrated = false;

  @override
  void dispose() {
    _policy.dispose();
    super.dispose();
  }

  void _hydrate(StudioModel? studio) {
    if (_hydrated || studio == null) return;
    _policy.text = studio.cancellationPolicy;
    _noticeHours = studio.cancellationHoursNotice;
    _refundPercent = studio.refundPercent;
    _hydrated = true;
  }

  bool _dirty(StudioModel studio) {
    return _policy.text.trim() != studio.cancellationPolicy ||
        _noticeHours != studio.cancellationHoursNotice ||
        _refundPercent.round() != studio.refundPercent.round();
  }

  Future<void> _save(AdminStudioController controller) async {
    final bool ok = await saveAdminStudioFields(
      controller,
      cancellationPolicy: _policy.text.trim(),
      cancellationHoursNotice: _noticeHours,
      refundPercent: _refundPercent,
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

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final StudioModel? studio = controller.studio;
    _hydrate(studio);
    if (studio == null) {
      return const EmptyState(
        title: 'Studio profile needed',
        message: 'Create the studio profile before setting policies.',
      );
    }

    return UnsavedChangesGuard(
      isDirty: _dirty(studio),
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                Text(
                  'Cancellation notice',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Row(
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Fewer hours',
                      onPressed: _noticeHours <= 0
                          ? null
                          : () => setState(() => _noticeHours -= 1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$_noticeHours hours',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    IconButton(
                      tooltip: 'More hours',
                      onPressed: _noticeHours >= 168
                          ? null
                          : () => setState(() => _noticeHours += 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Refund after the notice window',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Slider(
                  value: _refundPercent.clamp(0, 100),
                  max: 100,
                  divisions: 20,
                  label: '${_refundPercent.round()}%',
                  onChanged: (double value) {
                    setState(() => _refundPercent = value);
                  },
                ),
                AppCard(
                  child: Text(
                    StudioPolicyCopy.cancellationPreview(
                      noticeHours: _noticeHours,
                      refundPercent: _refundPercent,
                    ),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _policy,
                  label: 'Cancellation policy',
                  minLines: 3,
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                ),
              ],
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

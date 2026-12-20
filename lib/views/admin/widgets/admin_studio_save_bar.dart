import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';

class AdminStudioSaveBar extends StatelessWidget {
  const AdminStudioSaveBar({
    super.key,
    required this.visible,
    required this.onSave,
    this.saving = false,
    this.label = 'Save',
  });

  final bool visible;
  final bool saving;
  final VoidCallback onSave;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: AppButton(
        label: label,
        isLoading: saving,
        onPressed: saving ? null : onSave,
      ),
    );
  }
}

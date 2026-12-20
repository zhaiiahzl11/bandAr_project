import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/super_admin/super_admin_controller.dart';
import '../../core/design_system/design_system.dart';
import '../settings/account_settings_view.dart';
import '../shell/app_page_scaffold.dart';

class SuperAdminSettingsView extends StatefulWidget {
  const SuperAdminSettingsView({super.key});

  @override
  State<SuperAdminSettingsView> createState() => _SuperAdminSettingsViewState();
}

class _SuperAdminSettingsViewState extends State<SuperAdminSettingsView> {
  final TextEditingController _feeCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  bool _feeSeeded = false;

  @override
  void dispose() {
    _feeCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _run(Future<bool> action) async {
    final SuperAdminController controller = context
        .read<SuperAdminController>();
    final bool ok = await action;
    if (!mounted) return;
    final String? message = ok
        ? controller.infoMessage
        : controller.errorMessage;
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
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final AuthController auth = context.watch<AuthController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    if (!_feeSeeded && !controller.isLoading) {
      _feeCtrl.text = controller.settings.platformFeePercent.toStringAsFixed(1);
      _feeSeeded = true;
    }

    return AppPageScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.lg,
          AppSpacing.pageGutter,
          AppSpacing.xl,
        ),
        children: [
          Text('Platform settings', style: textTheme.headlineSmall),
          Text(
            'Fee, cities, and your Super Admin account.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (controller.isLoading)
            const LoadingSkeleton(lines: 4)
          else ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Platform fee', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _feeCtrl,
                    label: 'Fee percent',
                    hint: '0 to 100',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Save fee',
                    isLoading: controller.isSubmitting,
                    onPressed: controller.isSubmitting
                        ? null
                        : () async {
                            final double? percent = double.tryParse(
                              _feeCtrl.text.trim(),
                            );
                            if (percent == null) {
                              ToastService.show(
                                context,
                                'Enter a fee between 0 and 100.',
                                kind: ToastKind.error,
                              );
                              return;
                            }
                            await _run(
                              controller.savePlatformFee(
                                percent: percent,
                                actorUid: auth.currentUser?.uid,
                              ),
                            );
                          },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Cities', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  if (controller.settings.cities.isEmpty)
                    Text('No cities listed yet.', style: textTheme.bodySmall)
                  else
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: controller.settings.cities
                          .map(
                            (String city) => AppChip(
                              label: city,
                              onDeleted: controller.isSubmitting
                                  ? null
                                  : () async {
                                      final bool confirmed =
                                          await DialogService.confirm(
                                            context: context,
                                            title: 'Remove $city',
                                            message: 'Studios already using this city stay listed.',
                                            confirmLabel: 'Remove',
                                          );
                                      if (!confirmed || !mounted) return;
                                      await _run(
                                        controller.removeCity(
                                          city,
                                          actorUid: auth.currentUser?.uid,
                                        ),
                                      );
                                    },
                            ),
                          )
                          .toList(),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _cityCtrl,
                    label: 'Add city',
                    hint: 'e.g. Manila',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Add city',
                    variant: AppButtonVariant.secondary,
                    isLoading: controller.isSubmitting,
                    onPressed: controller.isSubmitting
                        ? null
                        : () async {
                            await _run(
                              controller.addCity(
                                _cityCtrl.text,
                                actorUid: auth.currentUser?.uid,
                              ),
                            );
                            if (!mounted) return;
                            if (controller.errorMessage == null) {
                              _cityCtrl.clear();
                            }
                          },
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Account', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          const AccountSettingsView(embedded: true),
        ],
      ),
    );
  }
}

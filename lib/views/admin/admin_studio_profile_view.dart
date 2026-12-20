import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/validators.dart';
import 'admin_studio_save.dart';
import 'widgets/admin_studio_save_bar.dart';

class AdminStudioProfileView extends StatefulWidget {
  const AdminStudioProfileView({super.key});

  @override
  State<AdminStudioProfileView> createState() => _AdminStudioProfileViewState();
}

class _AdminStudioProfileViewState extends State<AdminStudioProfileView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _contact = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _rules = TextEditingController();
  bool _hydrated = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    _contact.dispose();
    _description.dispose();
    _rules.dispose();
    super.dispose();
  }

  void _hydrate(AdminStudioController controller) {
    if (_hydrated) return;
    final studio = controller.studio;
    if (studio == null) {
      _hydrated = controller.isLoading ? false : true;
      return;
    }
    _name.text = studio.name;
    _address.text = studio.address;
    _city.text = studio.city;
    _contact.text = studio.contactNumber;
    _description.text = studio.description ?? '';
    _rules.text = studio.houseRules;
    _hydrated = true;
  }

  bool _dirty(AdminStudioController controller) {
    final studio = controller.studio;
    if (studio == null) {
      return _name.text.trim().isNotEmpty ||
          _address.text.trim().isNotEmpty ||
          _city.text.trim().isNotEmpty ||
          _contact.text.trim().isNotEmpty;
    }
    return _name.text.trim() != studio.name ||
        _address.text.trim() != studio.address ||
        _city.text.trim() != studio.city ||
        _contact.text.trim() != studio.contactNumber ||
        _description.text.trim() != (studio.description ?? '') ||
        _rules.text.trim() != studio.houseRules;
  }

  Future<void> _save(AdminStudioController controller) async {
    if (!_formKey.currentState!.validate()) return;
    final bool ok = controller.studio == null
        ? await controller.createOrUpdateProfile(
            name: _name.text,
            address: _address.text,
            city: _city.text,
            contactNumber: _contact.text,
            description: _description.text,
            houseRules: _rules.text,
            cancellationPolicy: 'Full refund if cancelled 24h before.',
            cancellationHoursNotice: 24,
            refundPercent: 0,
          )
        : await saveAdminStudioFields(
            controller,
            name: _name.text.trim(),
            address: _address.text.trim(),
            city: _city.text.trim(),
            contactNumber: _contact.text.trim(),
            description: _description.text.trim(),
            houseRules: _rules.text.trim(),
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
    if (ok) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    _hydrate(controller);
    final bool dirty = _dirty(controller);

    return UnsavedChangesGuard(
      isDirty: dirty,
      child: Column(
        children: <Widget>[
          Expanded(
            child: Form(
              key: _formKey,
              onChanged: () => setState(() {}),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  AppTextField(
                    controller: _name,
                    label: 'Studio name',
                    validator: (String? value) =>
                        Validators.requiredField(value, label: 'Studio name'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _description,
                    label: 'Description',
                    hint: 'What musicians should know before they book.',
                    minLines: 3,
                    maxLines: 5,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _address,
                    label: 'Address',
                    validator: (String? value) =>
                        Validators.requiredField(value, label: 'Address'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _city,
                    label: 'City',
                    validator: (String? value) =>
                        Validators.requiredField(value, label: 'City'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _contact,
                    label: 'Contact number',
                    keyboardType: TextInputType.phone,
                    validator: Validators.mobileNumber,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _rules,
                    label: 'House rules',
                    minLines: 3,
                    maxLines: 5,
                  ),
                ],
              ),
            ),
          ),
          AdminStudioSaveBar(
            visible: dirty || controller.studio == null,
            saving: controller.isSubmitting,
            label: controller.studio == null ? 'Create studio' : 'Save',
            onSave: () => _save(controller),
          ),
        ],
      ),
    );
  }
}

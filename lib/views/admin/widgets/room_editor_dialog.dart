import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../controllers/admin/admin_studio_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_ui.dart';
import '../../../models/equipment_addon_model.dart';
import '../../../models/room_model.dart';
import 'admin_ui.dart';

Future<void> showRoomEditorDialog(
  BuildContext context, {
  RoomModel? room,
}) async {
  final AdminStudioController controller = context
      .read<AdminStudioController>();
  if (controller.studio == null) {
    showAppToast(context, 'Create your studio profile first.');
    return;
  }

  await DialogService.formSheet<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return RoomEditorDialog(room: room);
    },
  );
}

class RoomEditorDialog extends StatefulWidget {
  const RoomEditorDialog({super.key, this.room});

  final RoomModel? room;

  @override
  State<RoomEditorDialog> createState() => _RoomEditorDialogState();
}

class _RoomEditorDialogState extends State<RoomEditorDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _capacity;
  late final TextEditingController _rate;
  late final TextEditingController _blockHours;
  late final TextEditingController _blockRate;
  late final TextEditingController _description;
  late final List<EquipmentAddonModel> _addons;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.room != null;

  @override
  void initState() {
    super.initState();
    final RoomModel? room = widget.room;
    _name = TextEditingController(text: room?.name ?? '');
    _capacity = TextEditingController(text: '${room?.capacity ?? 4}');
    _rate = TextEditingController(
      text: room == null ? '' : room.hourlyRate.toStringAsFixed(0),
    );
    _blockHours = TextEditingController(
      text: room == null || room.blockHours <= 0 ? '' : '${room.blockHours}',
    );
    _blockRate = TextEditingController(
      text: room == null || room.blockRate <= 0
          ? ''
          : room.blockRate.toStringAsFixed(0),
    );
    _description = TextEditingController(text: room?.description ?? '');
    _addons = List<EquipmentAddonModel>.from(
      room?.equipmentAddons ?? const <EquipmentAddonModel>[],
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _capacity.dispose();
    _rate.dispose();
    _blockHours.dispose();
    _blockRate.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _capacityValidator(String? value) {
    final String? empty = Validators.requiredField(value, label: 'Capacity');
    if (empty != null) return empty;
    final int? capacity = int.tryParse(value!.trim());
    if (capacity == null || capacity < 1) {
      return 'Enter a capacity of at least 1';
    }
    return null;
  }

  String? _rateValidator(String? value) {
    final String? empty = Validators.requiredField(value, label: 'Hourly rate');
    if (empty != null) return empty;
    final double? rate = double.tryParse(value!.trim());
    if (rate == null || rate <= 0) {
      return 'Enter a rate greater than zero';
    }
    return null;
  }

  String? _blockHoursValidator(String? value) {
    final String hoursText = value?.trim() ?? '';
    final String rateText = _blockRate.text.trim();
    if (hoursText.isEmpty && rateText.isEmpty) return null;
    final int? hours = int.tryParse(hoursText);
    if (hours == null || hours < 1 || hours > 12) {
      return 'Enter block hours from 1 to 12, or leave both blank';
    }
    return null;
  }

  String? _blockRateValidator(String? value) {
    final String rateText = value?.trim() ?? '';
    final String hoursText = _blockHours.text.trim();
    if (hoursText.isEmpty && rateText.isEmpty) return null;
    final double? rate = double.tryParse(rateText);
    if (rate == null || rate <= 0) {
      return 'Enter a block rate greater than zero';
    }
    return null;
  }

  Future<void> _addAddon() async {
    final EquipmentAddonModel? addon =
        await DialogService.formSheet<EquipmentAddonModel>(
          context: context,
          title: 'Equipment',
          builder: (BuildContext context) => const _AddonDialog(),
        );
    if (addon == null || !mounted) return;
    setState(() => _addons.add(addon));
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final AdminStudioController controller = context
        .read<AdminStudioController>();
    final bool ok = await controller.saveRoom(
      roomId: widget.room?.id,
      name: _name.text.trim(),
      capacity: int.parse(_capacity.text.trim()),
      hourlyRate: double.parse(_rate.text.trim()),
      description: _description.text.trim(),
      addons: _addons,
      isActive: widget.room?.isActive ?? true,
      blockHours: int.tryParse(_blockHours.text.trim()) ?? 0,
      blockRate: double.tryParse(_blockRate.text.trim()) ?? 0,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _saving = false;
      _error = controller.errorMessage ?? 'Could not save this room.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Size size = MediaQuery.sizeOf(context);
    final double maxHeight = size.height * 0.86;
    final double width = size.width < AppSpacing.dialogBreakpoint
        ? size.width - AppSpacing.xl
        : AppSpacing.dialogMaxWidth;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEdit ? 'Edit room' : 'Add room',
                  style: textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          controller: _name,
                          label: 'Room name',
                          textInputAction: TextInputAction.next,
                          validator: (String? value) =>
                              Validators.requiredField(
                                value,
                                label: 'Room name',
                              ),
                        ),
                        const AppFormGap(),
                        AppTextField(
                          controller: _description,
                          label: 'Description',
                          minLines: 2,
                          maxLines: 3,
                        ),
                        const AppFormGap(),
                        AppTextField(
                          controller: _capacity,
                          label: 'Capacity',
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: _capacityValidator,
                        ),
                        const AppFormGap(),
                        AppTextField(
                          controller: _rate,
                          label: 'Hourly rate',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                          validator: _rateValidator,
                        ),
                        const AppFormGap(),
                        AppTextField(
                          controller: _blockHours,
                          label: 'Block hours (optional)',
                          hint: 'Leave blank to use hourly pricing',
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: _blockHoursValidator,
                        ),
                        const AppFormGap(),
                        AppTextField(
                          controller: _blockRate,
                          label: 'Block rate (optional)',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                          validator: _blockRateValidator,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Equipment',
                                style: textTheme.titleSmall,
                              ),
                            ),
                            AppButton(
                              label: 'Add',
                              variant: AppButtonVariant.text,
                              expanded: false,
                              onPressed: _saving ? null : _addAddon,
                            ),
                          ],
                        ),
                        if (_addons.isEmpty)
                          Text(
                            'No equipment add-ons.',
                            style: textTheme.bodySmall,
                          )
                        else
                          ..._addons.map((EquipmentAddonModel addon) {
                            return Column(
                              children: [
                                const AdminHairline(),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(addon.name),
                                  subtitle: Text(
                                    DateTimeUtils.formatMoney(addon.fee),
                                  ),
                                  trailing: IconButton(
                                    tooltip: 'Remove',
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: _saving
                                        ? null
                                        : () => setState(
                                            () => _addons.remove(addon),
                                          ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        if (_error != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _error!,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.secondary,
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppButton(
                        label: 'Save',
                        isLoading: _saving,
                        onPressed: _saving ? null : _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddonDialog extends StatefulWidget {
  const _AddonDialog();

  @override
  State<_AddonDialog> createState() => _AddonDialogState();
}

class _AddonDialogState extends State<_AddonDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _fee = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _fee.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      EquipmentAddonModel(
        id: const Uuid().v4(),
        name: _name.text.trim(),
        fee: double.parse(_fee.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            label: 'Name',
            validator: (String? value) =>
                Validators.requiredField(value, label: 'Name'),
          ),
          const AppFormGap(),
          AppTextField(
            controller: _fee,
            label: 'Fee',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (String? value) {
              final String? empty = Validators.requiredField(
                value,
                label: 'Fee',
              );
              if (empty != null) return empty;
              final double? fee = double.tryParse(value!.trim());
              if (fee == null || fee < 0) {
                return 'Enter a fee of zero or more';
              }
              return null;
            },
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(label: 'Add', onPressed: _submit),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

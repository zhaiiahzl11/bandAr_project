import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/studio_model.dart';

class AdminStudioHoursView extends StatefulWidget {
  const AdminStudioHoursView({super.key});

  @override
  State<AdminStudioHoursView> createState() => _AdminStudioHoursViewState();
}

class _AdminStudioHoursViewState extends State<AdminStudioHoursView> {
  static const List<String> _days = <String>[
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];
  static const Map<String, String> _labels = <String, String>{
    'mon': 'Monday',
    'tue': 'Tuesday',
    'wed': 'Wednesday',
    'thu': 'Thursday',
    'fri': 'Friday',
    'sat': 'Saturday',
    'sun': 'Sunday',
  };

  Map<String, Map<String, String>>? _hours;

  Map<String, Map<String, String>> _fromStudio(StudioModel studio) {
    return <String, Map<String, String>>{
      for (final String day in _days)
        day: <String, String>{
          'open': studio.weeklyHours[day]?['open'] ?? '10:00',
          'close': studio.weeklyHours[day]?['close'] ?? '22:00',
          'closed': studio.weeklyHours[day]?['closed'] ?? 'false',
        },
    };
  }

  String? _error(Map<String, Map<String, String>> hours) {
    for (final String day in _days) {
      if (hours[day]?['closed'] == 'true') continue;
      final int? open = DateTimeUtils.parseHmToMinutes(hours[day]?['open']);
      final int? close = DateTimeUtils.parseHmToMinutes(hours[day]?['close']);
      if (open == null || close == null || close <= open) {
        return '${_labels[day]} close time must be after the open time.';
      }
    }
    return null;
  }

  Future<void> _persist(
    AdminStudioController controller,
    Map<String, Map<String, String>> next, {
    required Map<String, Map<String, String>> previous,
  }) async {
    final String? error = _error(next);
    if (error != null) {
      ToastService.warning(context, error);
      return;
    }
    setState(() => _hours = next);
    final bool ok = await controller.saveWeeklyHours(next);
    if (!mounted) return;
    if (!ok) {
      setState(() => _hours = previous);
      final String? message = controller.errorMessage;
      if (message != null) ToastService.error(context, message);
      return;
    }
    ToastService.show(
      context,
      'Opening hours saved.',
      kind: ToastKind.success,
      onUndo: () async {
        final bool undone = await controller.saveWeeklyHours(previous);
        if (!mounted) return;
        if (undone) setState(() => _hours = previous);
      },
    );
  }

  Future<void> _editTime(String day, String key) async {
    final AdminStudioController controller = context
        .read<AdminStudioController>();
    final StudioModel? studio = controller.studio;
    if (studio == null) return;
    final Map<String, Map<String, String>> current = _hours ?? _fromStudio(studio);
    final List<String> parts = (current[day]?[key] ?? '10:00').split(':');
    final TimeOfDay? picked = await DialogService.pickTime(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 10,
        minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
      ),
    );
    if (picked == null || !mounted) return;
    final Map<String, Map<String, String>> next = <String, Map<String, String>>{
      for (final MapEntry<String, Map<String, String>> entry in current.entries)
        entry.key: Map<String, String>.of(entry.value),
    };
    next[day]![key] =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _persist(controller, next, previous: current);
  }

  Future<void> _copyMonday() async {
    final AdminStudioController controller = context
        .read<AdminStudioController>();
    final StudioModel? studio = controller.studio;
    if (studio == null) return;
    final Map<String, Map<String, String>> current = _hours ?? _fromStudio(studio);
    final Map<String, String> source = current['mon']!;
    final Map<String, Map<String, String>> next = <String, Map<String, String>>{
      for (final String day in _days) day: Map<String, String>.of(source),
    };
    await _persist(controller, next, previous: current);
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final StudioModel? studio = controller.studio;
    if (studio == null) {
      return const EmptyState(
        title: 'Studio profile needed',
        message: 'Create the studio profile before setting hours.',
      );
    }
    final Map<String, Map<String, String>> hours = _hours ?? _fromStudio(studio);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: 'Copy Monday to all days',
            variant: AppButtonVariant.secondary,
            expanded: false,
            onPressed: controller.isSubmitting ? null : _copyMonday,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final String day in _days)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _labels[day]!,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Switch(
                        value: hours[day]!['closed'] != 'true',
                        onChanged: controller.isSubmitting
                            ? null
                            : (bool open) {
                                final Map<String, Map<String, String>> next =
                                    <String, Map<String, String>>{
                                      for (final MapEntry<
                                        String,
                                        Map<String, String>
                                      >
                                          entry
                                          in hours.entries)
                                        entry.key: Map<String, String>.of(
                                          entry.value,
                                        ),
                                    };
                                next[day]!['closed'] = open ? 'false' : 'true';
                                _persist(controller, next, previous: hours);
                              },
                      ),
                    ],
                  ),
                  if (hours[day]!['closed'] == 'true')
                    Text(
                      'Closed',
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  else
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        AppChip(
                          label: hours[day]!['open']!,
                          onTap: () => _editTime(day, 'open'),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          child: Text('–'),
                        ),
                        AppChip(
                          label: hours[day]!['close']!,
                          onTap: () => _editTime(day, 'close'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

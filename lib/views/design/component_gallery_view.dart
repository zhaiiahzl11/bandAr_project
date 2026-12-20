import 'package:flutter/material.dart';

import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';

/// Review surface for Step 1 tokens and components.
class ComponentGalleryView extends StatefulWidget {
  const ComponentGalleryView({super.key});

  @override
  State<ComponentGalleryView> createState() => _ComponentGalleryViewState();
}

class _ComponentGalleryViewState extends State<ComponentGalleryView> {
  ThemeMode _mode = ThemeMode.dark;
  String _segment = 'today';
  final TextEditingController _name = TextEditingController(text: 'Novice');
  final TextEditingController _price = TextEditingController(text: '200');

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _mode == ThemeMode.light ? AppTheme.light : AppTheme.dark,
      child: Builder(
        builder: (BuildContext themedContext) {
          final BandArColors colors = themedContext.bandar;
          return Scaffold(
            backgroundColor: colors.canvas,
            appBar: AppBar(
              title: const Text('Component gallery'),
              actions: <Widget>[
                IconButton(
                  tooltip: _mode == ThemeMode.dark
                      ? 'Switch to light'
                      : 'Switch to dark',
                  onPressed: () {
                    setState(() {
                      _mode = _mode == ThemeMode.dark
                          ? ThemeMode.light
                          : ThemeMode.dark;
                    });
                  },
                  icon: Icon(
                    _mode == ThemeMode.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: <Widget>[
                Text(
                  'BandAr owner system',
                  style: Theme.of(themedContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Light and dark tokens, shared components, and feedback.',
                  style: Theme.of(themedContext).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children:
                      <Widget>[
                        KpiCard(
                          label: 'Today',
                          value: 2200,
                          money: true,
                          trend: 12,
                          trendLabel: 'vs yesterday',
                        ),
                        KpiCard(
                          label: 'Upcoming',
                          value: 4,
                          trend: -1,
                          trendLabel: 'this week',
                        ),
                      ].map((Widget card) {
                        return SizedBox(width: 220, child: card);
                      }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    StatusBadge(status: 'confirmed'),
                    StatusBadge(status: 'pendingVerification'),
                    StatusBadge(status: 'awaitingPayment'),
                    StatusBadge(status: 'cancelled'),
                    StatusBadge(status: 'completed'),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                AppSegmentedControl<String>(
                  selected: _segment,
                  onChanged: (String value) => setState(() => _segment = value),
                  segments: const <ButtonSegment<String>>[
                    ButtonSegment<String>(value: 'today', label: Text('Today')),
                    ButtonSegment<String>(value: 'week', label: Text('Week')),
                    ButtonSegment<String>(value: 'month', label: Text('Month')),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    AppChip(label: 'Room A', selected: true, onTap: () {}),
                    AppChip(label: 'Room B', onTap: () {}),
                    AppChip(
                      label: 'Walk-in',
                      icon: Icons.add_rounded,
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _name,
                  label: 'Studio name',
                  prefixIcon: Icons.storefront_outlined,
                ),
                const AppFormGap(),
                AppTextField(
                  controller: _price,
                  label: 'Hourly rate',
                  prefixText: '₱',
                  suffixText: '/hr',
                  keyboardType: TextInputType.number,
                  helperText: 'Shown to musicians before they book.',
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Primary action',
                  onPressed: () {
                    ToastService.success(themedContext, 'Saved');
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Secondary action',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    ToastService.info(themedContext, 'Report generated.');
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Show warning',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    ToastService.warning(
                      themedContext,
                      'Unsaved changes will be lost.',
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Open confirm',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    DialogService.confirm(
                      context: themedContext,
                      title: 'Leave this screen?',
                      message: 'Unsaved edits will stay on this device only.',
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Open destructive',
                  variant: AppButtonVariant.destructive,
                  onPressed: () {
                    DialogService.destructiveConfirm(
                      context: themedContext,
                      title: 'Delete room',
                      message: 'This cannot be undone from this screen.',
                      impact:
                          'Deleting Room A will cancel 3 upcoming bookings.',
                      typeToConfirm: 'DELETE',
                      holdToConfirm: false,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Open sheet',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    DialogService.formSheet<void>(
                      context: themedContext,
                      title: 'Walk-in',
                      builder: (BuildContext sheetContext) {
                        return const EmptyState(
                          title: 'No slots left today',
                          message: 'Pick another date or add a blocked period.',
                          actionLabel: 'Close',
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                const Row(
                  children: <Widget>[
                    AppAvatar(name: 'Yuki Santos', size: AppSpacing.xxl),
                    SizedBox(width: AppSpacing.sm),
                    AppAvatar(name: 'Novice', size: AppSpacing.xxl),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const LoadingSkeleton(lines: 3),
                const SizedBox(height: AppSpacing.lg),
                EmptyState(
                  title: 'No bookings today',
                  message: 'Share your studio link or add a walk-in.',
                  actionLabel: 'Add walk-in',
                  onAction: () {},
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  DateTimeUtils.formatMoney(2200),
                  style: AppTypography.kpiStyle(colors.ink),
                ),
                Text(
                  DateTimeUtils.formatGroupDate(DateTime.now()),
                  style: Theme.of(themedContext).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          );
        },
      ),
    );
  }
}
